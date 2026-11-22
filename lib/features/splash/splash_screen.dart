import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/auth/auth_provider.dart';
import '../../core/auth/auth_state.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _navigateToHome();
  }

  /// La sesión ya se revisa al crear [authProvider] (token → `GET /users/me`).
  /// Aquí solo se espera a que termine (máx. 20 s) y el router decide:
  /// login si no hay sesión, o el inicio del modo activo.
  Future<void> _navigateToHome() async {
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    for (var i = 0; i < 80 && mounted; i++) {
      final auth = ref.read(authProvider);
      if (auth is! AuthInitial && auth is! AuthLoading) break;
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
    if (!mounted) return;
    context.go('/home');
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.primary,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.storefront, size: 80, color: AppColors.textInverse),
            SizedBox(height: 16),
            Text(
              'Jast',
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: AppColors.surface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
