import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/auth/auth_provider.dart';
import '../../../../core/utils/bolivian_phone_formatter.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/custom_text_input.dart';
import '../../../../core/theme/app_spacing.dart';

/// Pantalla 1 de «Olvidé mi contraseña»: `POST /auth/forgot-password`
/// `{ email, phone }`. El back responde siempre lo mismo (no revela si la cuenta
/// existe) y el correo trae un código de 6 dígitos (15 min). Después se
/// pasa a la pantalla del código con el correo ya cargado.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key, this.email});

  /// Correo ya escrito (al volver desde «Enviar otro código»).
  final String? email;

  @override
  ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.email ?? '');
  final _phone = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _email.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _loading = true);
    final email = _email.text.trim();
    final error = await ref.read(authProvider.notifier).forgotPassword(
      email,
      phone: '+591${_phone.text.trim()}',
    );
    if (!mounted) return;
    setState(() => _loading = false);
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Si los datos coinciden con una cuenta, te enviamos un código al correo.'),
      ),
    );
    context.pushReplacement('/auth/reset-password?email=${Uri.encodeQueryComponent(email)}');
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Olvidé mi contraseña')),
      body: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              Text(
                'El código llega solo al correo de tu cuenta. Escribe también el celular registrado.',
                style: textTheme.bodyMedium,
              ),
              const SizedBox(height: AppSpacing.lg),
              Text('Correo electrónico', style: textTheme.labelLarge),
              const SizedBox(height: AppSpacing.sm),
              CustomTextInput(
                controller: _email,
                hintText: 'nombre@correo.com',
                prefixIcon: Icons.mail_outline,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                validator: (val) {
                  final v = (val ?? '').trim();
                  if (v.isEmpty) return 'Campo requerido';
                  if (!v.contains('@')) return 'Correo no válido';
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.lg),
              Text('Celular de tu cuenta', style: textTheme.labelLarge),
              const SizedBox(height: AppSpacing.sm),
              TextFormField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                inputFormatters: const [BolivianPhoneFormatter()],
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.smartphone_outlined),
                  prefixText: '+591 ',
                  hintText: '70123456',
                ),
                validator: validateBolivianPhone,
              ),
              const SizedBox(height: AppSpacing.xl),
              PrimaryButton(text: 'Enviar código', isLoading: _loading, onPressed: _loading ? null : _submit),
              const SizedBox(height: AppSpacing.sm),
              TextButton(
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                onPressed: () => context.go('/auth/login'),
                child: const Text('Volver a iniciar sesión'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
