import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/register_screen.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../widgets/primary_button.dart';
import 'auth_provider.dart';
import 'auth_state.dart';

// La app se abre en la portada sin sesión: cualquiera puede mirar
// productos y tiendas. La cuenta se pide recién al comprar, vender,
// guardar, chatear o abrir algo personal.

bool isLoggedIn(WidgetRef ref) => ref.read(authProvider) is AuthAuthenticated;

const _kAuthModal = 'auth-modal';

/// Abre el login (o el registro) encima de la pantalla actual, sin
/// perderla. Se cierra solo al entrar. true si quedó con sesión.
Future<bool> openAuthModal(BuildContext context, WidgetRef ref, {bool register = false}) async {
  await Navigator.of(context, rootNavigator: true).push(authModalRoute(register: register));
  return isLoggedIn(ref);
}

/// Ruta del login/registro modal (marcada para cerrarse sola al entrar).
Route<void> authModalRoute({bool register = false}) => MaterialPageRoute<void>(
      settings: const RouteSettings(name: _kAuthModal),
      fullscreenDialog: true,
      builder: (_) => AuthModal(child: register ? const RegisterScreen(inModal: true) : const LoginScreen(inModal: true)),
    );

/// Cierra los login/registro modales en cuanto hay sesión.
class AuthModal extends ConsumerWidget {
  const AuthModal({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen<AuthState>(authProvider, (_, next) {
      if (next is AuthAuthenticated) {
        Navigator.of(context, rootNavigator: true).popUntil((r) => r.settings.name != _kAuthModal);
      }
    });
    return child;
  }
}

/// true si ya hay sesión. Si no, explica por qué hace falta entrar y abre
/// el login o el registro encima de la pantalla; si entra, devuelve true y
/// la acción sigue (agregar al carrito, comprar, chatear…).
Future<bool> requireLogin(BuildContext context, WidgetRef ref, {required String reason}) async {
  if (isLoggedIn(ref)) return true;
  final choice = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.margin, 0, AppSpacing.margin, AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.lock_person_outlined, size: 40, color: AppColors.primary),
            const SizedBox(height: AppSpacing.sm),
            Text('Ingresa a tu cuenta', textAlign: TextAlign.center, style: Theme.of(ctx).textTheme.headlineSmall),
            const SizedBox(height: AppSpacing.xs),
            Text(reason, textAlign: TextAlign.center, style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
            const SizedBox(height: AppSpacing.lg),
            PrimaryButton(text: 'Iniciar sesión', onPressed: () => Navigator.of(ctx).pop('login')),
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton(onPressed: () => Navigator.of(ctx).pop('register'), child: const Text('Crear una cuenta')),
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Seguir mirando')),
          ],
        ),
      ),
    ),
  );
  if (choice == null || !context.mounted) return false;
  return openAuthModal(context, ref, register: choice == 'register');
}
