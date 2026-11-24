import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart' show ImageSource;

import '../../core/auth/auth_provider.dart';
import '../../core/config/app_env.dart';
import '../../core/constants/app_enums.dart';
import '../../core/constants/enum_codec.dart';
import '../../core/network/api_call.dart';
import '../../core/network/dto/dto.dart';
import '../../core/network/storage_repository.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/status_labels.dart';
import '../../core/v4/v4_providers.dart';
import '../../core/v4/v4_widgets.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/status_badge.dart';

/// Verificación de identidad v4 (`/identity/verifications`): CI declarado +
/// consentimiento → anverso, reverso y selfie → revisión.
/// La usan la tienda (`SELLER`, para publicar)
/// y el repartidor (`RIDER`, para su solicitud). Si ya se verificó para un
/// propósito, el otro no repite.
class IdentityScreen extends ConsumerStatefulWidget {
  const IdentityScreen({super.key, this.purpose = IdentityPurpose.seller});
  final IdentityPurpose purpose;

  @override
  ConsumerState<IdentityScreen> createState() => _IdentityScreenState();
}

class _IdentityScreenState extends ConsumerState<IdentityScreen> {
  static const _pollInterval = Duration(seconds: 4);
  static const _maxPollTicks = 45;
  static const _maxPhotoBytes = 5 * 1000 * 1000;

  final _ci = TextEditingController();
  final _handledApprovals = <String>{};
  Timer? _pollTimer;
  IdentityVerificationDto? _observed;
  bool _consent = false;
  bool _busy = false;
  bool _retry = false;
  IdentityDocumentKind? _uploading;

  @override
  void initState() {
    super.initState();
    ref.listenManual(myVerificationsProvider, (_, next) => _observe(next), fireImmediately: true);
  }

  @override
  void didUpdateWidget(covariant IdentityScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.purpose != widget.purpose) {
      _pollTimer?.cancel();
      _observed = null;
      _observe(ref.read(myVerificationsProvider));
    }
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _ci.dispose();
    super.dispose();
  }

  IdentityVerificationDto? _latestForPurpose(List<IdentityVerificationDto> list) {
    IdentityVerificationDto? latest;
    for (final verification in list) {
      if (verification.purpose == widget.purpose &&
          (latest == null || verification.createdAt.isAfter(latest.createdAt))) {
        latest = verification;
      }
    }
    return latest;
  }

  void _observe(AsyncValue<List<IdentityVerificationDto>> value) {
    final data = value.asData;
    if (data == null || value.isLoading) return;
    final previous = _observed;
    final current = _latestForPurpose(data.value);
    _observed = current;
    if (current?.id == previous?.id && current?.status == previous?.status) return;

    _pollTimer?.cancel();
    if (current?.status == IdentityStatus.processing) {
      _pollTimer = Timer.periodic(_pollInterval, (timer) {
        if (timer.tick >= _maxPollTicks) timer.cancel();
        if (!ref.read(myVerificationsProvider).isLoading) {
          ref.invalidate(myVerificationsProvider);
        }
      });
    } else if (current != null &&
        current.status == IdentityStatus.approved &&
        previous?.id == current.id &&
        _handledApprovals.add(current.id)) {
      unawaited(HapticFeedback.lightImpact());
      unawaited(ref.read(authProvider.notifier).refreshMe());
    }
  }

  Future<void> _start() async {
    setState(() => _busy = true);
    final error = await runV4(ref, (r) => r.startVerification(purpose: widget.purpose, ciNumber: _ci.text.trim(), consent: _consent));
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (error == null) _retry = false;
    });
    v4Snack(context, error);
  }

  Future<void> _upload(IdentityVerificationDto v, IdentityDocumentKind kind) async {
    List<int> bytes = const [];
    var name = '${kind.api.toLowerCase()}.jpg';
    if (AppEnv.useApi) {
      final source = await showModalBottomSheet<ImageSource>(
        context: context,
        builder: (ctx) => SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            ListTile(leading: const Icon(Icons.photo_camera_outlined), title: const Text('Tomar foto'), onTap: () => Navigator.pop(ctx, ImageSource.camera)),
            ListTile(leading: const Icon(Icons.photo_library_outlined), title: const Text('Elegir de la galería'), onTap: () => Navigator.pop(ctx, ImageSource.gallery)),
          ]),
        ),
      );
      if (source == null || !mounted) return;
      final file = await pickPhoto(source: source, maxHeight: 2000);
      if (file == null || !mounted) return;
      if (await file.length() > _maxPhotoBytes) {
        if (mounted) v4Snack(context, 'La foto supera los 5 MB. Elige una foto más pequeña.');
        return;
      }
      bytes = await file.readAsBytes();
      name = file.name;
    }
    if (!mounted) return;
    setState(() => _uploading = kind);
    final error = await apiTry(() => ref.read(v4RepositoryProvider).uploadIdentityDocument(v.id, kind, bytes: bytes, filename: name));
    bumpV4(ref);
    if (!mounted) return;
    setState(() => _uploading = null);
    if (error == null) HapticFeedback.lightImpact();
    v4Snack(context, error);
  }

  Future<void> _submit(IdentityVerificationDto v) async {
    setState(() => _busy = true);
    IdentityActionResponseDto? result;
    final error = await runV4(ref, (r) async {
      result = await r.submitVerification(v.id);
    });
    if (!mounted) return;
    setState(() => _busy = false);
    v4Snack(context, error, result?.message ?? 'Enviado a revisión');
    if (error == null &&
        result?.status != IdentityStatus.approved &&
        result?.provider.toUpperCase() != 'DIDIT') {
      await ref.read(authProvider.notifier).refreshMe();
    }
  }

  @override
  Widget build(BuildContext context) {
    final mine = ref.watch(myVerificationsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(widget.purpose == IdentityPurpose.seller ? 'Verifica tu identidad' : 'Identidad del repartidor')),
      body: V4Async<List<IdentityVerificationDto>>(
        value: mine,
        builder: (list) {
          final sorted = [...list]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
          final current = _latestForPurpose(list);
          final other = sorted.where((v) => v.purpose != widget.purpose && v.status == IdentityStatus.approved).firstOrNull;
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.margin),
            children: [
              if (other != null && current == null) ...[
                V4Notice(
                  tone: V4Tone.success,
                  icon: Icons.verified_user_outlined,
                  text: 'Ya verificaste tu identidad como ${other.purpose.label.toLowerCase()}: no tienes que repetirlo.',
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              if (current == null || _retry)
                _StartStep(ci: _ci, consent: _consent, busy: _busy, onConsent: (v) => setState(() => _consent = v), onStart: _start)
              else
                ..._stepsFor(current),
            ],
          );
        },
      ),
    );
  }

  List<Widget> _stepsFor(IdentityVerificationDto v) {
    final text = Theme.of(context).textTheme;
    final header = V4Card(
      child: Row(
        children: [
          Icon(
            v.status == IdentityStatus.approved ? Icons.verified_user : Icons.badge_outlined,
            color: v.status == IdentityStatus.approved ? AppColors.successDark : AppColors.primaryDark,
            size: 32,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Verificación de ${v.purpose.label.toLowerCase()}', style: text.titleMedium),
                Text('Iniciada ${formatDateTime(v.createdAt.toLocal())}${v.attempts > 0 ? ' · intento ${v.attempts}' : ''}', style: text.bodySmall),
              ],
            ),
          ),
          StatusBadge(text: v.status.label, type: v.status.badge),
        ],
      ),
    );
    switch (v.status) {
      case IdentityStatus.approved:
        return [
          header,
          const SizedBox(height: AppSpacing.md),
          const V4Notice(tone: V4Tone.success, icon: Icons.check_circle_outline, text: 'Tu identidad está verificada.'),
          const SizedBox(height: AppSpacing.lg),
          PrimaryButton(text: 'Continuar', onPressed: () => context.canPop() ? context.pop() : context.go(widget.purpose == IdentityPurpose.seller ? '/store' : '/rider')),
        ];
      case IdentityStatus.processing:
      case IdentityStatus.manualReview:
        final isDidit = v.provider.toUpperCase() == 'DIDIT';
        final isProcessing = v.status == IdentityStatus.processing;
        return [
          header,
          const SizedBox(height: AppSpacing.md),
          if (isDidit && isProcessing)
            const V4Notice(
              leading: SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primaryDark),
              ),
              text: 'Estamos verificando tu carnet y tu selfie. Suele tardar menos de un minuto.',
            )
          else
            V4Notice(
              icon: Icons.hourglass_top,
              text: isDidit
                  ? 'Una persona revisará tus fotos. Te avisamos por notificación. Normalmente toma menos de un día hábil.'
                  : 'Estamos revisando tus fotos. Te avisamos por notificación; normalmente toma menos de un día hábil.',
            ),
        ];
      case IdentityStatus.rejected:
        return [
          header,
          const SizedBox(height: AppSpacing.md),
          V4Notice(tone: V4Tone.error, icon: Icons.error_outline, text: 'No pudimos verificarte: ${v.rejectionReason ?? 'las fotos no eran legibles'}.'),
          const SizedBox(height: AppSpacing.lg),
          PrimaryButton(text: 'Intentar de nuevo', icon: Icons.refresh, onPressed: () => setState(() => _retry = true)),
        ];
      case IdentityStatus.pending:
        final done = v.hasCiFront && v.hasCiBack && v.hasSelfie;
        return [
          header,
          const SizedBox(height: AppSpacing.md),
          _PhotoTile(
            kind: IdentityDocumentKind.ciFront,
            done: v.hasCiFront,
            busy: _uploading == IdentityDocumentKind.ciFront,
            hint: 'Todo el carnet dentro de la foto, sin reflejos.',
            onTap: () => _upload(v, IdentityDocumentKind.ciFront),
          ),
          _PhotoTile(
            kind: IdentityDocumentKind.ciBack,
            done: v.hasCiBack,
            busy: _uploading == IdentityDocumentKind.ciBack,
            hint: 'El reverso, con la huella y la firma visibles.',
            onTap: () => _upload(v, IdentityDocumentKind.ciBack),
          ),
          if (v.livenessChallenge != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              child: V4Notice(
                tone: V4Tone.warning,
                icon: Icons.front_hand_outlined,
                text: 'Para la selfie: ${v.livenessChallenge}. Así sabemos que eres tú y no una foto.',
              ),
            ),
          _PhotoTile(
            kind: IdentityDocumentKind.selfie,
            done: v.hasSelfie,
            busy: _uploading == IdentityDocumentKind.selfie,
            hint: v.livenessChallenge == null
                ? 'Tu cara de frente, con buena luz, sin lentes de sol ni gorra.'
                : 'Tu cara de frente, con el gesto y el código del recuadro.',
            onTap: () => _upload(v, IdentityDocumentKind.selfie),
          ),
          const SizedBox(height: AppSpacing.lg),
          PrimaryButton(text: 'Enviar a revisión', icon: Icons.send_outlined, isLoading: _busy, onPressed: done ? () => _submit(v) : null),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Usamos tus fotos solo para verificar tu identidad y las borramos tiempo después de la decisión.',
            style: text.bodySmall?.copyWith(color: AppColors.textTertiary),
          ),
        ];
    }
  }
}

class _StartStep extends StatelessWidget {
  const _StartStep({required this.ci, required this.consent, required this.busy, required this.onConsent, required this.onStart});
  final TextEditingController ci;
  final bool consent;
  final bool busy;
  final ValueChanged<bool> onConsent;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Necesitamos confirmar que eres tú', style: text.headlineSmall),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Vas a sacar 3 fotos: tu carnet por los dos lados y una selfie. Toma 2 minutos.',
          style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.lg),
        TextField(
          controller: ci,
          keyboardType: TextInputType.text,
          decoration: const InputDecoration(labelText: 'Número de carnet', hintText: 'Ej. 1234567 o 1234567-1B'),
        ),
        const SizedBox(height: AppSpacing.md),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: consent,
          onChanged: (v) => onConsent(v ?? false),
          title: const Text('Acepto que Jast use mis fotos y mi carnet solo para verificar mi identidad.'),
        ),
        const SizedBox(height: AppSpacing.md),
        ListenableBuilder(
          listenable: ci,
          builder: (_, __) => PrimaryButton(
            text: 'Empezar',
            isLoading: busy,
            onPressed: consent && ci.text.trim().length >= 5 ? onStart : null,
          ),
        ),
      ],
    );
  }
}

class _PhotoTile extends StatelessWidget {
  const _PhotoTile({required this.kind, required this.done, required this.busy, required this.hint, required this.onTap});
  final IdentityDocumentKind kind;
  final bool done;
  final bool busy;
  final String hint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: ListTile(
        leading: Icon(
          done ? Icons.check_circle : (kind == IdentityDocumentKind.selfie ? Icons.face_retouching_natural : Icons.credit_card),
          color: done ? AppColors.successDark : AppColors.primaryDark,
        ),
        title: Text(kind.label),
        subtitle: Text(done ? 'Lista. Toca para cambiarla.' : hint),
        trailing: busy ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.photo_camera_outlined),
        onTap: busy ? null : onTap,
      ),
    );
  }
}
