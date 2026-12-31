import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/auth/auth_provider.dart';
import '../../../../core/auth/auth_state.dart';
import '../../../../core/config/app_env.dart';
import '../../../../core/config/app_features.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/network/api_call.dart';
import '../../../../core/network/storage_repository.dart';
import '../../../../core/providers/orders_provider.dart';
import '../../../../core/providers/reviews_provider.dart';
import '../../../../core/providers/support_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/jota_pressable.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/status_badge.dart';

/// Qué se reporta (extra de la ruta `/support/report`).
class ReportTarget {
  const ReportTarget.order(String this.orderId) : reviewId = null;
  const ReportTarget.review(String this.reviewId) : orderId = null;
  final String? orderId;
  final String? reviewId;
}

/// Reportar un problema (`POST /support`):
/// - **ORDER**: el comprador, con el pago HELD_IN_ESCROW. Es una disputa:
///   congela los fondos hasta que un ADMIN resuelva.
/// - **REVIEW**: el comprador o el vendedor de esa reseña.
/// - **GENERAL** ([general]): «Otro problema» (cuenta, cobros, solicitud de
///   repartidor, otro), sin pedido ni reseña. Máximo 3 abiertas.
class ReportIssueScreen extends ConsumerStatefulWidget {
  const ReportIssueScreen({super.key, this.orderId, this.reviewId, this.general = false});

  final String? orderId;
  final String? reviewId;
  final bool general;

  @override
  ConsumerState<ReportIssueScreen> createState() => _ReportIssueScreenState();
}

class _ReportIssueScreenState extends ConsumerState<ReportIssueScreen> {
  String? _orderId;
  String? _selectedReason;
  bool _consent = true;
  bool _sending = false;
  final _detailsController = TextEditingController();

  /// Evidencia: URLs de `POST /storage/upload` (context=documents), máx. 3.
  final List<String> _photos = [];
  bool _uploading = false;
  static const _maxPhotos = 3;

  Future<void> _addPhoto() async {
    if (_uploading || _photos.length >= _maxPhotos) return;
    try {
      final file = await pickPhoto();
      if (file == null || !mounted) return;
      if (AppEnv.useMock) {
        setState(() => _photos.add('https://picsum.photos/seed/evidencia-${DateTime.now().millisecondsSinceEpoch}/400/400'));
        return;
      }
      setState(() => _uploading = true);
      final url = await ref.read(storageRepositoryProvider).upload(file, UploadContext.documents);
      if (mounted) setState(() => _photos.add(url));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(apiErrorText(e))));
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  static const _orderReasons = [
    ('damaged', 'Producto dañado o defectuoso', 'Golpes, roturas o fallas al encenderlo.', Icons.broken_image_outlined),
    ('mismatch', 'No coincide con la descripción', 'Color, capacidad, versión o accesorios distintos.', Icons.rule),
    ('not_received', 'No me llegó / demora excesiva', 'Figura como entregado sin recibirlo o el envío no avanza.', Icons.schedule_send),
    ('other', 'Otro problema con el pedido', 'Cualquier otro problema que requiera mediación de Jast.', Icons.more_horiz),
  ];

  static const _reviewReasons = [
    ('offensive', 'Reseña ofensiva', 'Insultos o lenguaje inapropiado.', Icons.gavel),
    ('fake', 'Reseña falsa o engañosa', 'No refleja la compra real.', Icons.report_gmailerrorred_outlined),
    ('contact', 'Enlaces prohibidos o spam', 'Enlaces ajenos a WhatsApp o publicidad.', Icons.block),
  ];

  List<(String, String, String, IconData)> get _generalReasons => [
    (SupportTopic.account.name, SupportTopic.account.label, 'Acceso, datos, verificación o configuración.', Icons.manage_accounts_outlined),
    if (AppFeatures.paymentsEnabled)
      (SupportTopic.payout.name, SupportTopic.payout.label, 'Lo que te paga la plataforma o un pago QR que no se refleja.', Icons.account_balance_wallet_outlined),
    if (AppFeatures.deliveryAvailable)
      (SupportTopic.rider.name, SupportTopic.rider.label, 'Tu solicitud para repartir o tu cuenta de repartidor.', Icons.two_wheeler),
    (SupportTopic.other.name, SupportTopic.other.label, 'Cualquier otra consulta para soporte.', Icons.more_horiz),
  ];

  bool get _isReview => widget.reviewId != null;
  bool get _isGeneral => widget.general && widget.reviewId == null && widget.orderId == null;

  List<(String, String, String, IconData)> get _reasons =>
      _isGeneral ? _generalReasons : (_isReview ? _reviewReasons : _orderReasons);

  @override
  void initState() {
    super.initState();
    _orderId = widget.orderId;
    _selectedReason = _reasons.first.$1;
  }

  @override
  void dispose() {
    _detailsController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final details = _detailsController.text.trim();
    if (details.length < 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cuéntanos qué pasó (mínimo 10 caracteres)')),
      );
      return;
    }
    if (!_consent) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Necesitamos tu autorización para revisar el caso')),
      );
      return;
    }
    final title = _reasons.firstWhere((r) => r.$1 == _selectedReason).$2;
    final auth = ref.read(authProvider);
    final userName = auth is AuthAuthenticated ? auth.name : 'Usuario';
    final support = ref.read(supportTicketsProvider.notifier);
    setState(() => _sending = true);
    final error = _isGeneral
        ? await support.openGeneral(
            topic: SupportTopic.values.firstWhere((t) => t.name == _selectedReason, orElse: () => SupportTopic.other),
            reason: details,
            userName: userName,
            imageUrls: _photos,
          )
        : _isReview
            ? await support.reportReview(reviewId: widget.reviewId!, reason: details, userName: userName, title: title, imageUrls: _photos)
            : await support.openOrderDispute(orderId: _orderId!, reason: details, userName: userName, title: title, imageUrls: _photos);
    if (mounted) setState(() => _sending = false);
    if (!mounted) return;
    if (error != null) {
      HapticFeedback.mediumImpact();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    context.pop();
    messenger.showSnackBar(
      SnackBar(
        content: Text(_isGeneral
            ? 'Consulta enviada. Te avisaremos cuando soporte responda (Mis reclamos).'
            : _isReview
                ? 'Reporte enviado. Soporte revisará la reseña.'
                : AppFeatures.paymentsEnabled
                    ? 'Disputa abierta. Tus fondos quedan congelados hasta que soporte resuelva.'
                    : 'Reporte enviado. Soporte revisará el pedido.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    // Sin pedido ni reseña: elegir uno de los pedidos que se pueden disputar.
    if (!_isReview && !_isGeneral && _orderId == null) {
      final eligible = ref
          .watch(myPurchasesProvider)
          .where((o) => o.paymentStatus == PaymentStatus.heldInEscrow)
          .toList();
      return Scaffold(
        appBar: AppBar(title: const Text('Reportar un problema')),
        body: eligible.isEmpty
            ? EmptyState(
                icon: Icons.support_agent_outlined,
                title: 'No hay pedidos para reportar',
                message: AppFeatures.paymentsEnabled
                    ? 'Puedes reportar un pedido mientras tu pago esté protegido (antes de que se libere al vendedor). '
                      'Para reportar una reseña, ábrela desde Mis reseñas.'
                    : 'Si no pudiste resolver el problema por chat con el vendedor, contacta a soporte desde «Otro problema».',
                actionText: 'Ver mis compras',
                onAction: () => context.push('/purchases'),
              )
            : ListView(
                padding: const EdgeInsets.all(AppSpacing.margin),
                children: [
                  Text('¿Con qué pedido tienes un problema?', style: textTheme.headlineMedium),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    AppFeatures.paymentsEnabled
                        ? 'Solo se pueden reportar pedidos con el pago protegido.'
                        : 'Selecciona el pedido que quieres reportar.',
                    style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  for (final o in eligible) ...[
                    JotaPressable(
                      onTap: () => setState(() => _orderId = o.id),
                      semanticLabel: o.title,
                      child: _OrderContext(order: o),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                ],
              ),
      );
    }

    final order = _orderId == null ? null : ref.watch(orderByIdProvider(_orderId!));
    final reasons = _reasons;

    return Scaffold(
      appBar: AppBar(title: Text(_isGeneral ? 'Otro problema' : (_isReview ? 'Reportar reseña' : 'Problema con el pedido'))),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.margin),
        children: [
          if (order != null) _OrderContext(order: order),
          if (_isReview) _ReviewContext(reviewId: widget.reviewId!),
          const SizedBox(height: AppSpacing.md),
          if (_isGeneral)
            Text(
              'Escríbenos lo que pasa y soporte te responde en «Mis reclamos». Si es por un pedido, mejor ábrelo desde el pedido.',
              style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
            ),
          if (!_isReview && !_isGeneral)
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.warningLight,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Text(
                AppFeatures.paymentsEnabled
                    ? 'Al enviar, se abre una disputa: el pago queda congelado y un mediador de Jast decide '
                      '(reembolso total, parcial o liberar al vendedor).'
                    : 'Cuéntale a soporte qué pasó con tu pedido.',
                style: textTheme.bodySmall?.copyWith(color: AppColors.warningDark),
              ),
            ),
          const SizedBox(height: AppSpacing.lg),
          Text(_isGeneral ? '¿Sobre qué es?' : '¿Cuál es el motivo?', style: AppTypography.textTheme.headlineMedium),
          const SizedBox(height: AppSpacing.sm),
          for (final r in reasons)
            JotaPressable(
              onTap: () => setState(() => _selectedReason = r.$1),
              child: Container(
                margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: _selectedReason == r.$1 ? AppColors.surfaceContainerLow : AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(color: _selectedReason == r.$1 ? AppColors.primary : AppColors.border),
                ),
                child: Row(
                  children: [
                    Icon(
                      _selectedReason == r.$1 ? Icons.radio_button_checked : Icons.radio_button_off,
                      color: _selectedReason == r.$1 ? AppColors.primary : AppColors.textDisabled,
                      size: 20,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(r.$2, style: textTheme.labelLarge),
                          Text(r.$3, style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
                        ],
                      ),
                    ),
                    Icon(r.$4, color: AppColors.textSecondary),
                  ],
                ),
              ),
            ),
          const SizedBox(height: AppSpacing.md),
          Text('Descripción', style: AppTypography.textTheme.headlineMedium),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: _detailsController,
            maxLines: 4,
            maxLength: 1000,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(hintText: 'Explica qué ocurrió...'),
          ),
          const SizedBox(height: AppSpacing.sm),
          // Evidencia: POST /storage/upload (context=documents) → imageUrls.
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (var i = 0; i < _photos.length; i++)
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.normal),
                      child: AppNetworkImage(url: _photos[i], width: 72, height: 72, iconSize: 20),
                    ),
                    Positioned(
                      top: -8,
                      right: -8,
                      child: IconButton.filledTonal(
                        tooltip: 'Quitar foto',
                        visualDensity: VisualDensity.compact,
                        iconSize: 16,
                        onPressed: () => setState(() => _photos.removeAt(i)),
                        icon: const Icon(Icons.close),
                      ),
                    ),
                  ],
                ),
              if (_photos.length < _maxPhotos)
                JotaPressable(
                  onTap: _uploading ? null : _addPhoto,
                  semanticLabel: 'Agregar foto de evidencia',
                  child: Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(AppRadius.normal),
                    ),
                    child: _uploading
                        ? const Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2)))
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.add_a_photo, color: AppColors.primary),
                              const SizedBox(height: 4),
                              Text('Fotos', style: AppTypography.textTheme.labelSmall),
                            ],
                          ),
                  ),
                ),
              Text('Opcional: hasta $_maxPhotos fotos como evidencia.', style: textTheme.bodySmall),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Checkbox(
                value: _consent,
                activeColor: AppColors.primary,
                onChanged: (val) => setState(() => _consent = val ?? true),
              ),
              Expanded(
                child: Text(
                  'Acepto que los datos y capturas se compartan con el equipo de Mediación Jast.',
                  style: textTheme.bodySmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          PrimaryButton(
            text: _isGeneral ? 'Enviar consulta' : (_isReview ? 'Enviar reporte' : 'Abrir disputa'),
            isLoading: _sending,
            onPressed: _sending ? null : _submit,
          ),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }
}

class _OrderContext extends StatelessWidget {
  const _OrderContext({required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: AppNetworkImage(url: order.coverImage, width: 56, height: 56, iconSize: 20),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(formatOrderCode(order.id), maxLines: 1, softWrap: false, overflow: TextOverflow.fade, style: AppTypography.mono),
                Text(order.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: textTheme.labelLarge),
                Text(order.sellerName, maxLines: 1, overflow: TextOverflow.ellipsis, style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary)),
                const SizedBox(height: AppSpacing.xs),
                StatusBadge.delivery(order.deliveryStatus),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewContext extends ConsumerWidget {
  const _ReviewContext({required this.reviewId});
  final String reviewId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final review = [
      for (final r in ref.watch(reviewsProvider))
        if (r.id == reviewId) r,
    ].firstOrNull;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: review == null
          ? Text('La reseña ya no está disponible.', style: textTheme.bodyMedium)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${review.authorName} · ${review.rating}★', style: textTheme.labelLarge),
                const SizedBox(height: AppSpacing.xs),
                Text(review.comment, style: textTheme.bodyMedium),
              ],
            ),
    );
  }
}
