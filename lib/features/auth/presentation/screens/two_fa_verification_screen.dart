import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/auth/auth_provider.dart';
import '../../../../core/auth/auth_state.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/error_state.dart';
import '../../../../core/widgets/primary_button.dart';

/// Segundo paso del login cuando la cuenta tiene 2FA. El router trae aquí
/// automáticamente al estar en [AuthTwoFactorRequired] y lleva a /home al
/// verificar. Límite del backend: 5 intentos por minuto (429).
class TwoFaVerificationScreen extends ConsumerStatefulWidget {
  const TwoFaVerificationScreen({super.key});

  @override
  ConsumerState<TwoFaVerificationScreen> createState() => _TwoFaVerificationScreenState();
}

class _TwoFaVerificationScreenState extends ConsumerState<TwoFaVerificationScreen> {
  final _controller = TextEditingController();
  bool _loading = false;
  String? _error;
  int _attempts = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    final code = _controller.text.trim();
    if (code.length != 6) {
      setState(() => _error = 'El código tiene 6 dígitos');
      return;
    }
    if (_attempts >= 5) {
      setState(() => _error = ErrorState.throttledMessage);
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
      _attempts++;
    });
    final error = await ref.read(authProvider.notifier).verifyTwoFa(code);
    if (!mounted) return;
    setState(() {
      _loading = false;
      _error = error;
    });
    if (error != null) HapticFeedback.mediumImpact();
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final phone = auth is AuthTwoFactorRequired ? auth.phone : '';
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Verificación en 2 pasos'),
        leading: IconButton(
          tooltip: 'Cancelar',
          icon: const Icon(Icons.close),
          onPressed: () => ref.read(authProvider.notifier).cancelTwoFa(),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        children: [
          const Icon(Icons.shield_outlined, size: 56, color: AppColors.primary),
          const SizedBox(height: AppSpacing.lg),
          Text('Ingresa tu código', style: textTheme.headlineLarge, textAlign: TextAlign.center),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Abre tu app autenticadora y escribe el código de 6 dígitos de Jast${phone.isEmpty ? '' : ' para $phone'}.',
            style: textTheme.bodyLarge?.copyWith(color: AppColors.textTertiary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.xl),
          TextField(
            controller: _controller,
            autofocus: true,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            maxLength: 6,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style: AppTypography.priceHero.copyWith(letterSpacing: 8),
            decoration: InputDecoration(counterText: '', hintText: '······', errorText: _error),
            onSubmitted: (_) => _verify(),
          ),
          const SizedBox(height: AppSpacing.xl),
          PrimaryButton(text: 'Verificar', isLoading: _loading, onPressed: _verify),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Modo prueba: cualquier código de 6 dígitos funciona, excepto 000000.',
            style: textTheme.bodySmall?.copyWith(color: AppColors.textDisabled),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
