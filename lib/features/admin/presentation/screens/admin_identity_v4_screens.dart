import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/network/dto/dto.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/status_labels.dart';
import '../../../../core/v4/v4_providers.dart';
import '../../../../core/v4/v4_widgets.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/status_badge.dart';

// Admin v4: revisión de identidad (carnet + selfie con gesto). 05-11-2026:
// ya no hay solicitudes para ser repartidor (el admin crea las cuentas en
// «Repartidores»).

final _identityFilterProvider = StateProvider.autoDispose<IdentityStatus?>((ref) => IdentityStatus.manualReview);

/// Cola de verificaciones (`/admin/identity/verifications`).
class AdminIdentityScreen extends ConsumerWidget {
  const AdminIdentityScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(_identityFilterProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Verificación de identidad')),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(AppSpacing.margin, AppSpacing.sm, AppSpacing.margin, 0),
            child: Row(children: [
              for (final s in [IdentityStatus.manualReview, IdentityStatus.pending, IdentityStatus.approved, IdentityStatus.rejected]) ...[
                ChoiceChip(label: Text(s.label), selected: status == s, onSelected: (_) => ref.read(_identityFilterProvider.notifier).state = s),
                const SizedBox(width: AppSpacing.xs),
              ],
              ChoiceChip(label: const Text('Todas'), selected: status == null, onSelected: (_) => ref.read(_identityFilterProvider.notifier).state = null),
            ]),
          ),
          Expanded(
            child: V4Async<IdentityReviewPageDto>(
              value: ref.watch(adminVerificationsProvider(status)),
              builder: (page) => page.data.isEmpty
                  ? const Center(child: Text('No hay verificaciones con ese filtro'))
                  : ListView.separated(
                      padding: const EdgeInsets.all(AppSpacing.margin),
                      itemCount: page.data.length,
                      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
                      itemBuilder: (_, i) {
                        final v = page.data[i];
                        return V4Card(
                          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => AdminIdentityDetailScreen(id: v.id))),
                          child: Row(children: [
                            const Icon(Icons.badge_outlined, color: AppColors.primaryDark),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(v.user.displayName ?? v.user.email, style: Theme.of(context).textTheme.labelLarge),
                                Text('${v.purpose.label} · ${formatDateTime(v.createdAt.toLocal())} · intento ${v.attempts}', style: Theme.of(context).textTheme.bodySmall),
                              ]),
                            ),
                            StatusBadge(text: v.status.label, type: v.status.badge),
                          ]),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Detalle para decidir: fotos, CI declarado, OCR, gesto pedido y el mismo
/// CI en otras cuentas.
class AdminIdentityDetailScreen extends ConsumerWidget {
  const AdminIdentityDetailScreen({super.key, required this.id});
  final String id;

  Future<void> _decide(BuildContext context, WidgetRef ref, IdentityStatus decision) async {
    String? reason;
    if (decision == IdentityStatus.rejected) {
      reason = await v4AskText(context, title: 'Motivo del rechazo', hint: 'Ej. la selfie no muestra el gesto pedido');
      if (reason == null) return;
    }
    if (!context.mounted) return;
    final error = await runV4(ref, (r) => r.decideVerification(id, decision: decision, reason: reason));
    if (!context.mounted) return;
    v4Snack(context, error, decision == IdentityStatus.approved ? 'Identidad aprobada' : 'Verificación rechazada');
    if (error == null) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Revisar identidad')),
      body: V4Async<IdentityAdminDetailDto>(
        value: ref.watch(adminVerificationProvider(id)),
        builder: (v) {
          final text = Theme.of(context).textTheme;
          Widget photo(String label, String? url) => Expanded(
                child: Column(children: [
                  AspectRatio(
                    aspectRatio: 1,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      child: url == null
                          ? const ColoredBox(color: AppColors.surfaceContainerLow, child: Icon(Icons.image_not_supported_outlined))
                          : AppNetworkImage(url: url, width: double.infinity, height: double.infinity, iconSize: 24),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(label, style: text.bodySmall),
                ]),
              );
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.margin),
            children: [
              V4Card(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(child: Text(v.user.displayName ?? v.user.email, style: text.titleMedium)),
                    StatusBadge(text: v.status.label, type: v.status.badge),
                  ]),
                  V4Row('Para', v.purpose.label),
                  V4Row('Correo', v.user.email),
                  V4Row('Celular', v.user.phone),
                  V4Row('CI declarado', v.ciNumber ?? '—', strong: true),
                  V4Row('OCR coincide', v.ocrMatched == null ? 'Sin dato' : (v.ocrMatched! ? 'Sí' : 'No')),
                  if (v.faceMatchScore != null) V4Row('Parecido rostro', v4Percent(v.faceMatchScore! * 100)),
                  if (v.livenessScore != null) V4Row('Prueba de vida', v4Percent(v.livenessScore! * 100)),
                  V4Row('Intentos', '${v.attempts}'),
                ]),
              ),
              if (v.livenessChallenge != null) ...[
                const SizedBox(height: AppSpacing.md),
                V4Notice(tone: V4Tone.warning, icon: Icons.front_hand_outlined, text: 'Gesto pedido: ${v.livenessChallenge}'),
              ],
              if (v.sameCiInOtherAccounts.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                V4Notice(
                  tone: V4Tone.error,
                  icon: Icons.people_alt_outlined,
                  text: 'El mismo CI aparece en ${v.sameCiInOtherAccounts.length} otra(s) cuenta(s): '
                      '${v.sameCiInOtherAccounts.map((s) => '${s.purpose.label} (${s.status.label})').join(', ')}.',
                ),
              ],
              const V4SectionTitle('Fotos'),
              Row(children: [
                photo('Anverso', v.ciFrontUrl),
                const SizedBox(width: AppSpacing.sm),
                photo('Reverso', v.ciBackUrl),
                const SizedBox(width: AppSpacing.sm),
                photo('Selfie', v.selfieUrl),
              ]),
              if (v.ocrData != null) ...[
                const V4SectionTitle('OCR del anverso'),
                Text(v.ocrData!.entries.map((e) => '${e.key}: ${e.value}').join('\n'), style: text.bodySmall),
              ],
              const SizedBox(height: AppSpacing.xl),
              if (v.status == IdentityStatus.manualReview || v.status == IdentityStatus.processing)
                Row(children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(foregroundColor: AppColors.errorDark),
                      onPressed: () => _decide(context, ref, IdentityStatus.rejected),
                      child: const Text('Rechazar'),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(child: FilledButton(onPressed: () => _decide(context, ref, IdentityStatus.approved), child: const Text('Aprobar'))),
                ]),
            ],
          );
        },
      ),
    );
  }
}
