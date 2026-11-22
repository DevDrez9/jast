import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/auth/auth_provider.dart';
import '../../../../core/auth/auth_state.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/secondary_button.dart';
import '../../../../core/widgets/status_badge.dart';

/// Verificación en 2 pasos (solo vendedores):
/// `POST /auth/2fa/generate` → escanear el QR → `POST /auth/2fa/enable { token }`.
/// Para desactivar: `POST /auth/2fa/disable { token }` (también pide código).
/// Con 2FA activo, el login devuelve un tempToken y pide el código.
class EnableTwoFaScreen extends ConsumerStatefulWidget {
  const EnableTwoFaScreen({super.key});

  @override
  ConsumerState<EnableTwoFaScreen> createState() => _EnableTwoFaScreenState();
}

class _EnableTwoFaScreenState extends ConsumerState<EnableTwoFaScreen> {
  final _formKey = GlobalKey<FormState>();
  final _controller = TextEditingController();
  String? _secret;
  String? _qrCode;
  String? _loadError;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    final auth = ref.read(authProvider);
    if (auth is AuthAuthenticated && !auth.twoFactorEnabled) _generate();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    setState(() => _loadError = null);
    try {
      final data = await ref.read(authProvider.notifier).generateTwoFactor();
      if (!mounted || data == null) return;
      setState(() {
        _secret = data.secret;
        _qrCode = data.qrCode;
      });
    } catch (e) {
      if (mounted) setState(() => _loadError = e.toString());
    }
  }

  Future<void> _submit({required bool enable}) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _loading = true);
    final error = await ref.read(authProvider.notifier).setTwoFactor(enable, code: _controller.text);
    if (!mounted) return;
    setState(() => _loading = false);
    if (error != null) {
      HapticFeedback.mediumImpact();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    HapticFeedback.lightImpact();
    final messenger = ScaffoldMessenger.of(context);
    context.pop();
    messenger.showSnackBar(SnackBar(
      content: Text(enable
          ? 'Verificación en 2 pasos activada. Te pediremos el código al iniciar sesión.'
          : 'Verificación en 2 pasos desactivada'),
    ));
  }

  /// `qrCode` llega como data URL (`data:image/png;base64,...`).
  Widget _qr() {
    final qr = _qrCode;
    if (qr == null || qr.isEmpty || !qr.contains(',')) {
      return const Icon(Icons.qr_code_2, size: 140, color: AppColors.secondary);
    }
    try {
      return Image.memory(base64Decode(qr.split(',').last), width: 180, height: 180);
    } catch (_) {
      return const Icon(Icons.qr_code_2, size: 140, color: AppColors.secondary);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final enabled = auth is AuthAuthenticated && auth.twoFactorEnabled;
    final textTheme = Theme.of(context).textTheme;

    final codeField = TextFormField(
      controller: _controller,
      keyboardType: TextInputType.number,
      maxLength: 6,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: const InputDecoration(hintText: 'Código de 6 dígitos', counterText: ''),
      validator: (v) => (v == null || v.length != 6) ? 'Debe tener 6 dígitos' : null,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Verificación en 2 pasos')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.margin),
          children: [
            Row(
              children: [
                Text('Estado:', style: textTheme.labelLarge),
                const SizedBox(width: AppSpacing.sm),
                StatusBadge(
                  text: enabled ? 'Activada' : 'Desactivada',
                  type: enabled ? BadgeType.success : BadgeType.neutral,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Protege tu tienda: además de tu contraseña, te pediremos un código de tu app autenticadora (Google Authenticator, Authy).',
              style: textTheme.bodyLarge?.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.xl),
            if (enabled) ...[
              Text('Para desactivarla, escribe el código actual de tu app', style: textTheme.labelLarge),
              const SizedBox(height: AppSpacing.sm),
              codeField,
              const SizedBox(height: AppSpacing.lg),
              SecondaryButton(text: 'Desactivar', onPressed: _loading ? null : () => _submit(enable: false)),
            ] else if (_loadError != null) ...[
              Text(_loadError!, style: textTheme.bodyMedium?.copyWith(color: AppColors.errorDark)),
              TextButton(onPressed: _generate, child: const Text('Reintentar')),
            ] else if (_secret == null) ...[
              const Center(child: CircularProgressIndicator()),
            ] else ...[
              Text('1. Escanea el QR o agrega la clave en tu app autenticadora', style: textTheme.labelLarge),
              const SizedBox(height: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    _qr(),
                    const SizedBox(height: AppSpacing.sm),
                    SelectableText(_secret!, style: AppTypography.mono.copyWith(fontSize: 14)),
                    TextButton.icon(
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: _secret!));
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Clave copiada')));
                      },
                      icon: const Icon(Icons.copy, size: 16),
                      label: const Text('Copiar clave'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              Text('2. Escribe el código que muestra la app', style: textTheme.labelLarge),
              const SizedBox(height: AppSpacing.sm),
              codeField,
              const SizedBox(height: AppSpacing.xl),
              PrimaryButton(text: 'Activar', isLoading: _loading, onPressed: () => _submit(enable: true)),
            ],
          ],
        ),
      ),
    );
  }
}
