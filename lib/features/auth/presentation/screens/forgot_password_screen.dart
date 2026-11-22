import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/auth/auth_provider.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/custom_text_input.dart';
import '../../../../core/theme/app_spacing.dart';

/// Pantalla 1 de «Olvidé mi contraseña»: `POST /auth/forgot-password`
/// `{ email }`. El back responde siempre lo mismo (no revela si el correo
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
  bool _loading = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _loading = true);
    final email = _email.text.trim();
    final error = await ref.read(authProvider.notifier).forgotPassword(email);
    if (!mounted) return;
    setState(() => _loading = false);
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    context.pushReplacement('/auth/reset-password?email=${Uri.encodeQueryComponent(email)}');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Olvidé mi contraseña')),
      body: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              const Text('Escribe el correo de tu cuenta. Te enviaremos un código de 6 dígitos para crear una contraseña nueva.'),
              const SizedBox(height: AppSpacing.lg),
              CustomTextInput(
                controller: _email,
                hintText: 'Correo electrónico',
                prefixIcon: Icons.mail_outline,
                keyboardType: TextInputType.emailAddress,
                validator: (val) {
                  final v = (val ?? '').trim();
                  if (v.isEmpty) return 'Campo requerido';
                  if (!v.contains('@')) return 'Correo no válido';
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.xl),
              PrimaryButton(text: 'Enviar código', isLoading: _loading, onPressed: _loading ? null : _submit),
              const SizedBox(height: AppSpacing.sm),
              TextButton(onPressed: () => context.go('/auth/login'), child: const Text('Volver a iniciar sesión')),
            ],
          ),
        ),
      ),
    );
  }
}
