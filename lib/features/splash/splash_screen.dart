import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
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

  // Igual que la pantalla nativa (flutter_native_splash): fondo negro y el
  // logo a 192 dp, para que el paso de una a otra no se note.
  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: Image(
          image: AssetImage('assets/branding/splash_logo.png'),
          width: 192,
          height: 192,
          semanticLabel: 'Jast',
        ),
      ),
    );
  }
}
