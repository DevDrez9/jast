import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/auth/auth_provider.dart';
import '../../core/auth/auth_state.dart';
import '../../core/config/app_env.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/bolivian_phone_formatter.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/primary_button.dart';
import '../auth/data/auth_repository.dart';

/// Cambiar el correo o el celular con la sesión iniciada (guía back
/// 15-10-2026 §2), en dos pasos:
/// 1. `POST /users/me/contact-change { email | phone, currentPassword }` →
///    código de 6 dígitos (10 min). El del correo llega al correo nuevo; el
///    del celular, por ahora, al correo de la cuenta (`channel: EMAIL`).
/// 2. `POST /users/me/contact-change/:changeId/confirm { code }` → perfil +
///    `accessToken` nuevo (el back cierra las demás sesiones).
class ChangeContactScreen extends ConsumerStatefulWidget {
  const ChangeContactScreen({super.key, required this.phone});

  /// true: cambiar celular. false: cambiar correo.
  final bool phone;

  @override
  ConsumerState<ChangeContactScreen> createState() => _ChangeContactScreenState();
}

class _ChangeContactScreenState extends ConsumerState<ChangeContactScreen> {
  final _formKey = GlobalKey<FormState>();
  final _value = TextEditingController();
  final _password = TextEditingController();
  final _code = TextEditingController();
  bool _busy = false;
  bool _showPassword = false;

  /// Errores del back, en el campo que corresponde.
  String? _valueError;
  String? _passwordError;
  String? _codeError;

  ContactChangeRequest? _request;
  Timer? _timer;
  int _secondsLeft = 0;

  bool get _isPhone => widget.phone;

  /// Valor que se manda: `+591` + 8 dígitos o el correo.
  String get _newValue => _isPhone ? '+591${_value.text.trim()}' : _value.text.trim();

  @override
  void dispose() {
    _timer?.cancel();
    _value.dispose();
    _password.dispose();
    _code.dispose();
    super.dispose();
  }

  void _startCountdown(DateTime expiresAt) {
    _timer?.cancel();
    void tick() {
      final left = expiresAt.difference(DateTime.now()).inSeconds;
      if (!mounted) return;
      setState(() => _secondsLeft = left < 0 ? 0 : left);
      if (left <= 0) _timer?.cancel();
    }

    tick();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => tick());
  }

  Future<void> _requestCode() async {
    setState(() {
      _valueError = null;
      _passwordError = null;
      _codeError = null;
    });
    if (_request == null && !(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _busy = true);
    final result = await ref.read(authProvider.notifier).requestContactChange(
          email: _isPhone ? null : _newValue,
          phone: _isPhone ? _newValue : null,
          currentPassword: _password.text,
        );
    if (!mounted) return;
    setState(() => _busy = false);
    final error = result.error;
    if (error != null) {
      HapticFeedback.mediumImpact();
      setState(() {
        if (error == ContactChangeMessages.wrongPassword) {
          _passwordError = error;
        } else if (error.contains('igual al actual') || error.contains('ya está en uso')) {
          _valueError = error;
        }
      });
      // Volvemos al paso 1 para corregir el dato o la contraseña.
      if (_request != null) setState(() => _request = null);
      if (_passwordError == null && _valueError == null) _snack(error);
      return;
    }
    final request = result.request!;
    _code.clear();
    setState(() => _request = request);
    _startCountdown(request.expiresAt);
  }

  Future<void> _confirm() async {
    final request = _request;
    if (request == null) return;
    final code = _code.text.trim();
    if (!RegExp(r'^\d{6}$').hasMatch(code)) {
      setState(() => _codeError = 'El código debe tener 6 dígitos');
      return;
    }
    setState(() {
      _busy = true;
      _codeError = null;
    });
    final error = await ref.read(authProvider.notifier).confirmContactChange(request.changeId, code);
    if (!mounted) return;
    setState(() => _busy = false);
    if (error != null) {
      HapticFeedback.mediumImpact();
      if (error.contains('ya está en uso')) {
        // Alguien lo tomó entre medio: volver al paso 1.
        setState(() {
          _request = null;
          _valueError = error;
        });
        _timer?.cancel();
        return;
      }
      setState(() => _codeError = error);
      return;
    }
    _timer?.cancel();
    HapticFeedback.lightImpact();
    if (_isPhone) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Celular actualizado'),
          content: Text('Desde ahora inicias sesión con ${_prettyPhone(_newValue)}.'),
          actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Entendido'))],
        ),
      );
    } else {
      _snack('Listo, tu correo ahora es $_newValue');
    }
    if (mounted) context.pop();
  }

  static String _prettyPhone(String phone) {
    final d = phone.replaceAll(RegExp(r'[^0-9]'), '');
    final local = d.length > 8 ? d.substring(d.length - 8) : d;
    return '+591 $local';
  }

  void _snack(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final user = auth is AuthAuthenticated ? auth : null;
    final textTheme = Theme.of(context).textTheme;
    final request = _request;
    final current = _isPhone ? (user?.phone ?? '') : (user?.email ?? '');

    return Scaffold(
      appBar: AppBar(title: Text(_isPhone ? 'Cambiar celular' : 'Cambiar correo')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.margin),
          children: [
            Text(_isPhone ? 'Celular actual' : 'Correo actual', style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary)),
            Text(current.isEmpty ? 'Sin dato' : current, style: textTheme.bodyLarge),
            const SizedBox(height: AppSpacing.lg),
            if (request == null) ..._step1(textTheme) else ..._step2(textTheme, request),
          ],
        ),
      ),
    );
  }

  List<Widget> _step1(TextTheme textTheme) => [
        Text(_isPhone ? 'Celular nuevo' : 'Correo nuevo', style: textTheme.labelLarge),
        const SizedBox(height: AppSpacing.sm),
        TextFormField(
          controller: _value,
          keyboardType: _isPhone ? TextInputType.number : TextInputType.emailAddress,
          autocorrect: false,
          inputFormatters: _isPhone ? const [BolivianPhoneFormatter()] : null,
          decoration: InputDecoration(
            hintText: _isPhone ? '70123456' : 'nuevo@correo.com',
            prefixText: _isPhone ? '+591 ' : null,
            prefixIcon: Icon(_isPhone ? Icons.smartphone_outlined : Icons.mail_outline),
            errorText: _valueError,
            errorMaxLines: 3,
          ),
          validator: (v) {
            final t = (v ?? '').trim();
            if (t.isEmpty) return 'Requerido';
            if (_isPhone) {
              return RegExp(r'^[567]\d{7}$').hasMatch(t) ? null : 'Celular boliviano de 8 dígitos';
            }
            return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(t) ? null : 'Correo no válido';
          },
        ),
        const SizedBox(height: AppSpacing.lg),
        Text('Contraseña actual', style: textTheme.labelLarge),
        const SizedBox(height: AppSpacing.sm),
        TextFormField(
          controller: _password,
          obscureText: !_showPassword,
          decoration: InputDecoration(
            hintText: 'Para confirmar que eres tú',
            prefixIcon: const Icon(Icons.lock_outline),
            errorText: _passwordError,
            suffixIcon: IconButton(
              tooltip: _showPassword ? 'Ocultar contraseña' : 'Mostrar contraseña',
              icon: Icon(_showPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined),
              onPressed: () => setState(() => _showPassword = !_showPassword),
            ),
          ),
          validator: (v) => (v ?? '').isEmpty ? 'Escribe tu contraseña actual' : null,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          _isPhone
              ? 'Te enviaremos un código para confirmar. El celular es con el que inicias sesión.'
              : 'Te enviaremos un código al correo nuevo para confirmar que es tuyo.',
          style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
        ),
        const SizedBox(height: AppSpacing.xl),
        PrimaryButton(text: 'Enviar código', isLoading: _busy, onPressed: _busy ? null : _requestCode),
      ];

  List<Widget> _step2(TextTheme textTheme, ContactChangeRequest request) {
    final expired = _secondsLeft <= 0;
    return [
      Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(AppRadius.md)),
        child: Row(
          children: [
            Icon(request.bySms ? Icons.sms_outlined : Icons.mark_email_read_outlined, color: AppColors.primaryDark),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                request.bySms ? 'Te enviamos un SMS con el código.' : 'Te enviamos un código a ${request.sentTo}.',
                style: textTheme.bodyMedium?.copyWith(color: AppColors.primaryDark),
              ),
            ),
          ],
        ),
      ),
      if (_isPhone && !request.bySms) ...[
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Por ahora el código del celular llega al correo de tu cuenta.',
          style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
        ),
      ],
      const SizedBox(height: AppSpacing.lg),
      Text('Código de 6 dígitos', style: textTheme.labelLarge),
      const SizedBox(height: AppSpacing.sm),
      TextField(
        controller: _code,
        autofocus: true,
        keyboardType: TextInputType.number,
        textAlign: TextAlign.center,
        style: textTheme.headlineMedium?.copyWith(letterSpacing: 8),
        inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
        decoration: InputDecoration(hintText: '••••••', errorText: _codeError, errorMaxLines: 3, counterText: ''),
        onSubmitted: (_) => _confirm(),
      ),
      const SizedBox(height: AppSpacing.sm),
      Text(
        expired ? 'El código venció. Pide uno nuevo.' : 'Vence en ${formatCountdown(_secondsLeft)}',
        style: textTheme.bodySmall?.copyWith(color: expired ? AppColors.errorDark : AppColors.textTertiary),
      ),
      if (AppEnv.isDemo) ...[
        const SizedBox(height: AppSpacing.xs),
        Text('Modo demo: el código es $kDemoCode.', style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary)),
      ],
      const SizedBox(height: AppSpacing.xl),
      PrimaryButton(text: 'Confirmar', isLoading: _busy, onPressed: _busy || expired ? null : _confirm),
      const SizedBox(height: AppSpacing.sm),
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          TextButton(
            onPressed: _busy
                ? null
                : () {
                    _timer?.cancel();
                    setState(() {
                      _request = null;
                      _codeError = null;
                    });
                  },
            child: const Text('Cambiar el dato'),
          ),
          TextButton.icon(
            onPressed: _busy ? null : _requestCode,
            icon: const Icon(Icons.refresh),
            label: Text(_codeError != null && ContactChangeMessages.needsNewCode(_codeError!) ? 'Enviar otro código' : 'Reenviar código'),
          ),
        ],
      ),
    ];
  }
}
