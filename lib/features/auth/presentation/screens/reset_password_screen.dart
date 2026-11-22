import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/auth/auth_provider.dart';
import '../../../../core/config/app_env.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/custom_text_input.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/validators.dart';

/// Pantalla 2 de «Olvidé mi contraseña» (guía back 15-10-2026 §3):
/// código de 6 dígitos + contraseña nueva →
/// `POST /auth/reset-password { email, code, password }`.
///
/// Si se abre desde el enlace del correo (`/reset-password?token=…`), usa
/// `{ token, password }` como antes. Restablecer cierra las sesiones de los
/// otros teléfonos.
class ResetPasswordScreen extends ConsumerStatefulWidget {
  const ResetPasswordScreen({super.key, this.token, this.email});

  final String? token;
  final String? email;

  @override
  ConsumerState<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.email ?? '');
  final _code = TextEditingController();
  final _pass = TextEditingController();
  bool _loading = false;
  String? _codeError;

  bool get _withToken => widget.token != null && widget.token!.isNotEmpty;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _codeError = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _loading = true);
    final auth = ref.read(authProvider.notifier);
    final error = _withToken
        ? await auth.resetPassword(token: widget.token!, password: _pass.text)
        : await auth.resetPasswordWithCode(email: _email.text.trim(), code: _code.text.trim(), password: _pass.text);
    if (!mounted) return;
    setState(() => _loading = false);
    if (error != null) {
      HapticFeedback.mediumImpact();
      final codeProblem = error.contains('Código') || error.contains('código') || error.contains('intentos');
      if (!_withToken && codeProblem) {
        setState(() => _codeError = error);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      }
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Contraseña actualizada. Inicia sesión.')),
    );
    context.go('/auth/login');
  }

  void _sendAnother() {
    final email = _email.text.trim();
    context.pushReplacement('/auth/forgot-password${email.isEmpty ? '' : '?email=${Uri.encodeQueryComponent(email)}'}');
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(_withToken ? 'Restablecer contraseña' : 'Ingresa el código')),
      body: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              if (!_withToken) ...[
                const Text('Si el correo está registrado, te enviamos un código de 6 dígitos. Vence en 15 minutos.'),
                const SizedBox(height: AppSpacing.md),
                CustomTextInput(
                  hintText: 'Correo electrónico',
                  prefixIcon: Icons.mail_outline,
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  validator: (v) => (v ?? '').trim().contains('@') ? null : 'Correo no válido',
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _code,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  style: textTheme.headlineMedium?.copyWith(letterSpacing: 8),
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
                  decoration: InputDecoration(hintText: '••••••', labelText: 'Código', errorText: _codeError, errorMaxLines: 3),
                  validator: (v) => RegExp(r'^\d{6}$').hasMatch((v ?? '').trim()) ? null : 'El código debe tener 6 dígitos',
                ),
                if (AppEnv.isDemo)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xs),
                    child: Text('Modo demo: el código es $kDemoCode.', style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary)),
                  ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(onPressed: _loading ? null : _sendAnother, icon: const Icon(Icons.refresh), label: const Text('Enviar otro código')),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              CustomTextInput(
                hintText: 'Nueva contraseña',
                obscureText: true,
                controller: _pass,
                validator: validateStrongPassword, // misma regla que el registro
              ),
              const SizedBox(height: AppSpacing.md),
              CustomTextInput(
                hintText: 'Repetir la contraseña nueva',
                obscureText: true,
                validator: (val) => val != _pass.text ? 'Las contraseñas no coinciden' : null,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Mínimo 8 caracteres, con mayúscula, minúscula y un número o símbolo. Al cambiarla se cierra la sesión en tus otros teléfonos.',
                style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
              ),
              const SizedBox(height: AppSpacing.xl),
              PrimaryButton(text: 'Guardar contraseña', isLoading: _loading, onPressed: _loading ? null : _submit),
            ],
          ),
        ),
      ),
    );
  }
}
