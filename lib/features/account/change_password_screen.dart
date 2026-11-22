import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/auth/auth_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/primary_button.dart';

/// Cambiar contraseña con la sesión iniciada (confianza, diales 2/2/5).
/// `POST /auth/change-password { currentPassword, newPassword }`, 5 por
/// minuto. Misma regla de contraseña que el registro. El token actual sigue
/// válido: no se cierra la sesión.
class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  ConsumerState<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  bool _saving = false;
  bool _show = false;
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _error = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    final error = await ref.read(authProvider.notifier).changePassword(
          currentPassword: _current.text,
          newPassword: _next.text,
        );
    if (!mounted) return;
    setState(() {
      _saving = false;
      _error = error;
    });
    if (error != null) {
      HapticFeedback.mediumImpact();
      return;
    }
    HapticFeedback.lightImpact();
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Listo, cambiaste tu contraseña')));
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    InputDecoration deco(String hint) => InputDecoration(
          hintText: hint,
          suffixIcon: IconButton(
            tooltip: _show ? 'Ocultar' : 'Mostrar',
            icon: Icon(_show ? Icons.visibility_off_outlined : Icons.visibility_outlined),
            onPressed: () => setState(() => _show = !_show),
          ),
        );

    return Scaffold(
      appBar: AppBar(title: const Text('Cambiar contraseña')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.margin),
          children: [
            Text('Contraseña actual', style: textTheme.labelLarge),
            const SizedBox(height: AppSpacing.sm),
            TextFormField(
              controller: _current,
              obscureText: !_show,
              decoration: deco('La que usas para entrar'),
              validator: (v) => (v ?? '').isEmpty ? 'Escribe tu contraseña actual' : null,
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('Contraseña nueva', style: textTheme.labelLarge),
            const SizedBox(height: AppSpacing.sm),
            TextFormField(
              controller: _next,
              obscureText: !_show,
              decoration: deco('Mínimo 8 caracteres'),
              validator: validateStrongPassword,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Mayúsculas, minúsculas y al menos un número o símbolo.',
              style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('Repite la contraseña nueva', style: textTheme.labelLarge),
            const SizedBox(height: AppSpacing.sm),
            TextFormField(
              controller: _confirm,
              obscureText: !_show,
              decoration: deco('Igual a la anterior'),
              validator: (v) => v != _next.text ? 'Las contraseñas no coinciden' : null,
            ),
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.md),
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(color: AppColors.errorLight, borderRadius: BorderRadius.circular(AppRadius.md)),
                child: Text(_error!, style: textTheme.bodyMedium?.copyWith(color: AppColors.errorDark)),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Tu sesión en este teléfono sigue abierta. Si entraste desde otro dispositivo, esa sesión sigue activa hasta que venza (7 días).',
              style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary, height: 1.5),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        padding: const EdgeInsets.fromLTRB(AppSpacing.margin, AppSpacing.md, AppSpacing.margin, AppSpacing.md),
        child: SafeArea(
          top: false,
          child: PrimaryButton(text: 'Cambiar contraseña', isLoading: _saving, onPressed: _saving ? null : _submit),
        ),
      ),
    );
  }
}
