import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart' show ImageSource;
import 'package:url_launcher/url_launcher.dart';

import '../../core/auth/auth_provider.dart';
import '../../core/config/app_env.dart';
import '../../core/config/app_features.dart';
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

/// Verificación de identidad con Didit para vendedores y con fotos para
/// repartidores.
class IdentityScreen extends ConsumerStatefulWidget {
  const IdentityScreen({
    super.key,
    this.purpose = IdentityPurpose.seller,
    this.diditReturn = false,
    this.fromStoreSetup = false,
  });
  final bool fromStoreSetup;
  final IdentityPurpose purpose;
  final bool diditReturn;

  @override
  ConsumerState<IdentityScreen> createState() => _IdentityScreenState();
}

class _IdentityScreenState extends ConsumerState<IdentityScreen> with WidgetsBindingObserver {
  static const _pollInterval = Duration(seconds: 4);
  static const _maxPollTicks = 45;
  static const _maxDiditPollTicks = 30;
  static const _maxPhotoBytes = 5 * 1000 * 1000;

  final _ci = TextEditingController();
  final _handledApprovals = <String>{};
  Timer? _pollTimer;
  Timer? _diditPollTimer;
  String? _openedDiditId;
  String? _returnedDiditId;
  bool _diditCallbackPending = false;
  bool _syncingDidit = false;

  IdentityVerificationDto? _observed;
  bool _consent = false;
  bool _busy = false;
  bool _retry = false;
  IdentityDocumentKind? _uploading;

  bool get _isSeller => widget.purpose == IdentityPurpose.seller;

  @override
  void initState() {
    super.initState();
    if (_isSeller && !ref.read(AppFeatures.sellerIdentityRequired)) return;
    WidgetsBinding.instance.addObserver(this);
    _diditCallbackPending = widget.diditReturn;
    ref.listenManual(myVerificationsProvider, (_, next) => _observe(next), fireImmediately: true);
  }

  @override
  void didUpdateWidget(covariant IdentityScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.purpose != widget.purpose) {
      _pollTimer?.cancel();
      _diditPollTimer?.cancel();
      _openedDiditId = null;
      _returnedDiditId = null;
      _observed = null;
      _observe(ref.read(myVerificationsProvider));
    }
    if (widget.diditReturn && !oldWidget.diditReturn) {
      _diditCallbackPending = true;
      _handleDiditCallback();
    }
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _diditPollTimer?.cancel();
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
    _handleDiditCallback();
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
        previous?.id == current.id) {
      _handleApproval(current.id);
    }
  }

  void _handleApproval(String id) {
    if (!_handledApprovals.add(id)) return;
    unawaited(HapticFeedback.lightImpact());
    unawaited(ref.read(authProvider.notifier).refreshMe());
  }

  bool _canSyncDidit(IdentityVerificationDto? verification) =>
      _isSeller &&
      verification != null &&
      verification.provider.toUpperCase() == 'DIDIT' &&
      (verification.status == IdentityStatus.pending ||
          verification.status == IdentityStatus.processing ||
          verification.status == IdentityStatus.manualReview);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final id = _openedDiditId;
    if (state != AppLifecycleState.resumed || !_isSeller || id == null) return;
    final current = _observed;
    if (current?.id == id && !_canSyncDidit(current)) {
      _openedDiditId = null;
      return;
    }
    _checkDiditReturn(id);
  }

  void _handleDiditCallback() {
    final current = _observed;
    if (!_diditCallbackPending || current == null) return;
    _diditCallbackPending = false;
    if (!_canSyncDidit(current)) return;
    final id = current.id;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _observed?.id == id && _canSyncDidit(_observed)) {
        _checkDiditReturn(id);
      }
    });
  }

  void _checkDiditReturn(String id) {
    _openedDiditId = null;
    if (_returnedDiditId == id) return;
    _returnedDiditId = id;
    unawaited(_syncDidit(id, showError: true));
    _diditPollTimer?.cancel();
    _diditPollTimer = Timer.periodic(_pollInterval, (timer) {
      final current = _observed;
      if (current?.id != id || current?.status != IdentityStatus.pending) {
        timer.cancel();
        return;
      }
      if (timer.tick >= _maxDiditPollTicks) timer.cancel();
      unawaited(_syncDidit(id));
    });
  }

  Future<void> _syncDidit(String id, {bool showError = false}) async {
    if (_syncingDidit || !ref.read(AppFeatures.sellerIdentityRequired)) return;
    _syncingDidit = true;
    IdentityVerificationDto? result;
    final error = await apiTry(() async {
      result = await ref.read(v4RepositoryProvider).syncDidit(id);
    });
    if (!mounted) return;
    _syncingDidit = false;
    final status = result?.status;
    if (status != null && status != IdentityStatus.pending) {
      _diditPollTimer?.cancel();
    }
    if (_isSeller && status == IdentityStatus.approved) _handleApproval(id);
    ref.invalidate(myVerificationsProvider);
    if (showError && error != null) v4Snack(context, error);
  }

  Future<void> _openDidit({bool continuing = false}) async {
    if (_busy || _syncingDidit || !ref.read(AppFeatures.sellerIdentityRequired)) return;
    setState(() => _busy = true);
    final ci = _ci.text.trim();
    final error = await apiTry(() async {
      final result = await ref.read(v4RepositoryProvider).startDiditSession(
        purpose: widget.purpose,
        ciNumber: continuing || ci.isEmpty ? null : ci,
        consent: continuing || _consent,
      );
      if (!mounted || !ref.read(AppFeatures.sellerIdentityRequired)) return;
      setState(() => _retry = false);
      ref.invalidate(myVerificationsProvider);
      final url = result.sessionUrl;
      if (url == null) {
        if (result.status == IdentityStatus.approved) _handleApproval(result.id);
        return;
      }
      final uri = Uri.parse(url);
      _diditPollTimer?.cancel();
      _returnedDiditId = null;
      if (result.provider.toUpperCase() == 'DIDIT') _openedDiditId = result.id;
      var opened = false;
      try {
        opened = await launchUrl(uri, mode: LaunchMode.inAppBrowserView) ||
            await launchUrl(uri, mode: LaunchMode.externalApplication);
      } finally {
        if (!opened) _openedDiditId = null;
      }
      if (mounted && !opened) {
        v4Snack(context, 'No pudimos abrir Didit. Intenta de nuevo.');
      }
    });
    if (!mounted) return;
    setState(() => _busy = false);
    v4Snack(context, error);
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
    if (_isSeller && !ref.watch(AppFeatures.sellerIdentityRequired)) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: TextButton(
          onPressed: () => context.go('/home'),
          child: const Text('Volver al inicio'),
        )),
      );
    }
    final mine = ref.watch(myVerificationsProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(_isSeller ? 'Verifica tu identidad' : 'Identidad del repartidor'),
        actions: [
          if (widget.fromStoreSetup)
            TextButton(
              onPressed: () => context.pop(),
              child: const Text('Hacerlo después'),
            ),
        ],
      ),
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
              if (current == null || _retry ||
                  (_isSeller && current.status == IdentityStatus.pending &&
                      current.provider.toUpperCase() != 'DIDIT'))
                _StartStep(
                  seller: _isSeller,
                  ci: _ci,
                  consent: _consent,
                  busy: _busy,
                  onConsent: (v) => setState(() => _consent = v),
                  onStart: _isSeller ? () => _openDidit() : _start,
                )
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
          StatusBadge(
            text: v.status == IdentityStatus.pending && v.provider.toUpperCase() == 'DIDIT' ? 'Pendiente' : v.status.label,
            type: v.status.badge,
          ),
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
              text: _isSeller && isDidit
                  ? 'Didit está revisando tu verificación. Te avisamos por notificación.'
                  : isDidit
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
        if (_isSeller) {
          return [
            header,
            const SizedBox(height: AppSpacing.md),
            V4Card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Tu verificación con Didit está pendiente', style: text.titleMedium),
                  const SizedBox(height: AppSpacing.md),
                  PrimaryButton(
                    text: 'Continuar en Didit',
                    isLoading: _busy,
                    onPressed: () => _openDidit(continuing: true),
                  ),
                  TextButton(
                    onPressed: _busy ? null : () => _syncDidit(v.id, showError: true),
                    child: const Text('Ya terminé, revisar estado'),
                  ),
                ],
              ),
            ),
          ];
        }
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
  const _StartStep({required this.seller, required this.ci, required this.consent, required this.busy, required this.onConsent, required this.onStart});
  final bool seller;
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
          seller
              ? 'Didit va a pedirte una foto de tu carnet por ambos lados y una selfie en vivo. Toma 2 minutos.'
              : 'Vas a sacar 3 fotos: tu carnet por los dos lados y una selfie. Toma 2 minutos.',
          style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.lg),
        TextField(
          controller: ci,
          keyboardType: TextInputType.text,
          decoration: InputDecoration(
            labelText: seller ? 'Número de carnet (opcional)' : 'Número de carnet',
            helperText: seller ? 'Si lo pones, Didit lo compara con tu carnet' : null,
            hintText: 'Ej. 1234567 o 1234567-1B',
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: consent,
          onChanged: (v) => onConsent(v ?? false),
          title: Text(seller
              ? 'Acepto que Didit use mis fotos y mi carnet solo para verificar mi identidad.'
              : 'Acepto que Jast use mis fotos y mi carnet solo para verificar mi identidad.'),
        ),
        const SizedBox(height: AppSpacing.md),
        ListenableBuilder(
          listenable: ci,
          builder: (_, __) => PrimaryButton(
            text: seller ? 'Verificar con Didit' : 'Empezar',
            isLoading: busy,
            onPressed: consent && (seller || ci.text.trim().length >= 5) ? onStart : null,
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
