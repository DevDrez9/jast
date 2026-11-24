import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/auth/auth_provider.dart';
import '../../../../core/auth/auth_state.dart';
import '../../../../core/auth/require_login.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/custom_text_input.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import 'package:jota_store/core/widgets/jota_pressable.dart';
import '../../../../core/config/app_env.dart';
import '../../../../core/widgets/app_drawer.dart';

/// Login. Se abre como pantalla (pestaña «Ingresar» o al entrar a algo
/// personal) o **modal** encima del producto/tienda ([inModal]) cuando el
/// visitante quiere comprar, guardar o chatear: al entrar se cierra solo
/// y la acción sigue.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key, this.inModal = false});

  final bool inModal;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final formKey = GlobalKey<FormState>();
  bool _validateOnInteraction = false;
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  /// POST /auth/login (mock). El router redirige a /home cuando el estado
  /// pasa a AuthAuthenticated; aquí solo mostramos carga y errores.
  Future<void> _submit() async {
    if (_isLoading) return;
    if (!_validateOnInteraction) setState(() => _validateOnInteraction = true);
    if (!(formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);
    final identifier = '+591${_identifierController.text.trim()}';
    await ref.read(authProvider.notifier).login(identifier, _passwordController.text);
    if (!mounted) return;
    setState(() => _isLoading = false);
    // Los errores se muestran en el banner del formulario.
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      // Menú ☰: modo demo / servidor (se elige antes de iniciar sesión).
      drawer: const AppDrawer(),
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        // Sin sesión se puede seguir mirando la portada.
        leading: IconButton(
          tooltip: widget.inModal ? 'Cerrar' : 'Volver al inicio',
          icon: const Icon(Icons.close),
          onPressed: () {
            if (widget.inModal || context.canPop()) {
              Navigator.of(context).maybePop();
            } else {
              context.go('/home');
            }
          },
        ),
        actions: [
          if (AppEnv.allowDemo)
          Builder(
            builder: (context) => Padding(
              padding: const EdgeInsets.only(right: AppSpacing.sm),
              child: ActionChip(
                avatar: Icon(AppEnv.isDemo ? Icons.science_outlined : Icons.cloud_done_outlined, size: 18),
                label: Text(AppEnv.isDemo ? 'Modo demo' : 'Servidor'),
                onPressed: () => Scaffold.of(context).openDrawer(),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Header
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppColors.secondarySurface,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(color: AppColors.shadow.withValues(alpha: 0.1), blurRadius: 8, offset: const Offset(0, 4)),
                  ],
                ),
                child: const Icon(Icons.shopping_bag, color: AppColors.primaryOnDark, size: 32),
              ),
              const SizedBox(height: AppSpacing.md),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.circle, size: 8, color: AppColors.primary),
                    SizedBox(width: 4),
                    Text('Comercio Oficial Bolivia', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              const Text('¡Hola de nuevo!', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
              const SizedBox(height: AppSpacing.sm),
              const Text('Ingresa a Jast y accede a miles de ofertas y tiendas locales.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.textSecondary)),
              const SizedBox(height: AppSpacing.xl),

              // Form Container
              Container(
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.xl),
                  boxShadow: [BoxShadow(color: AppColors.shadow.withValues(alpha: 0.05), blurRadius: 10)],
                ),
                child: Form(
                  key: formKey,
                  autovalidateMode: _validateOnInteraction ? AutovalidateMode.onUserInteraction : AutovalidateMode.disabled,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Mensajes del backend: credenciales, cuenta suspendida
                      // (401 "Tu cuenta está suspendida o fue eliminada…"),
                      // sesión vencida o baneo por strikes del chat.
                      Consumer(builder: (context, ref, _) {
                        final auth = ref.watch(authProvider);
                        if (auth is! AuthError || _isLoading) return const SizedBox.shrink();
                        return Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: AppSpacing.md),
                          padding: const EdgeInsets.all(AppSpacing.sm),
                          decoration: BoxDecoration(color: AppColors.errorLight, borderRadius: BorderRadius.circular(AppRadius.md)),
                          child: Text(auth.message, style: const TextStyle(color: AppColors.errorDark, fontSize: 12)),
                        );
                      }),
                      // El backend solo acepta login por celular (+591) y contraseña.
                      const Text('Número de Celular', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                            decoration: BoxDecoration(color: AppColors.surfaceContainerLow, borderRadius: BorderRadius.circular(AppRadius.xl)),
                            child: const Text('🇧🇴 +591', style: TextStyle(fontWeight: FontWeight.bold)),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: CustomTextInput(
                              controller: _identifierController,
                              hintText: '77890123',
                              suffixIcon: Icons.phone_iphone,
                              keyboardType: TextInputType.phone,
                              textInputAction: TextInputAction.next,
                              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(8)],
                              validator: (val) => val == null || val.isEmpty ? 'Requerido' : null,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      const Text('Contraseña', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                      const SizedBox(height: 4),
                      CustomTextInput(
                        controller: _passwordController,
                        hintText: '••••••••',
                        prefixIcon: Icons.lock,
                        obscureText: true,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _submit(),
                        validator: (val) => val == null || val.isEmpty ? 'Requerido' : null,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () => context.push('/auth/forgot-password'),
                          child: const Text('¿Olvidaste tu contraseña?', style: TextStyle(fontSize: 12, color: AppColors.primary)),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      PrimaryButton(
                        text: 'Iniciar sesión',
                        isLoading: _isLoading,
                        onPressed: _submit,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text('¿No tienes cuenta todavía? ', textAlign: TextAlign.center),
                  JotaPressable(
                    onTap: () {
                      if (widget.inModal) {
                        Navigator.of(context).pushReplacement(authModalRoute(register: true));
                      } else {
                        final from = GoRouterState.of(context).uri.queryParameters['from'];
                        context.go(from == null ? '/auth/register' : '/auth/register?from=${Uri.encodeComponent(from)}');
                      }
                    },
                    child: const Text('Regístrate aquí', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.verified_user, color: AppColors.primary, size: 16),
                  SizedBox(width: 4),
                  Text('Plataforma 100% boliviana • Conexión cifrada SSL', style: TextStyle(fontSize: 10, color: AppColors.textSecondary)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
