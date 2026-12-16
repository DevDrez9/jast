import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/auth/auth_provider.dart';
import '../../../../core/auth/require_login.dart';
import '../../../../core/config/app_features.dart';
import '../../../../core/utils/bolivian_phone_formatter.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/utils/legal_links.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/custom_text_input.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import 'package:jota_store/core/widgets/jota_pressable.dart';

/// Registro. Como el login, puede abrirse modal ([inModal]) encima de la
/// pantalla que el visitante estaba mirando.
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key, this.inModal = false});

  final bool inModal;
  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  bool _quieroVender = false;
  bool _termsCheck = false;
  bool _privacyCheck = false;
  bool _submitting = false;
  final _formKey = GlobalKey<FormState>();
  bool _validateOnInteraction = false;
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _ciController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _ciController.dispose();
    super.dispose();
  }

  /// Registro con aceptación de términos y privacidad y `ci` opcional.
  /// Devuelve la sesión directamente. Con `ci` la cuenta ya es vendedora
  /// (tienda provisional, KYC sin verificar) y sigue el onboarding:
  /// perfil de tienda → KYC → cuenta bancaria.
  Future<void> _submit() async {
    if (!_termsCheck) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Debes aceptar los términos y condiciones')),
      );
      return;
    }
    if (!_privacyCheck) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Debes aceptar la política de privacidad')),
      );
      return;
    }
    if (!_validateOnInteraction) setState(() => _validateOnInteraction = true);
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _submitting = true);
    final error = await ref.read(authProvider.notifier).register(
          displayName: _nameController.text.trim().isEmpty ? null : _nameController.text.trim(),
          email: _emailController.text.trim(),
          phone: '+591${_phoneController.text.trim()}',
          password: _passwordController.text,
          acceptTerms: _termsCheck,
          acceptPrivacy: _privacyCheck,
          ci: _quieroVender ? _ciController.text.trim() : null,
        );
    // El router redirige: comprador → /home, vendedor nuevo → /store/profile.
    if (!mounted) return;
    setState(() => _submitting = false);
    // 409: "El correo electrónico, celular o carnet de identidad ya están registrados".
    if (error != null) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
  }

  Widget _legalLink(BuildContext context, LegalLink link, {String? label}) => Semantics(
    link: true,
    child: InkWell(
      onTap: () => link.open(context),
      child: Text(label ?? link.label, style: const TextStyle(
        fontSize: 11,
        color: AppColors.primary,
        decoration: TextDecoration.underline,
      )),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final identityRequired = ref.watch(AppFeatures.sellerIdentityRequired);
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        scrolledUnderElevation: 0,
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
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.xl),
          child: Form(
            key: _formKey,
            autovalidateMode: _validateOnInteraction ? AutovalidateMode.onUserInteraction : AutovalidateMode.disabled,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.secondarySurface.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.verified_user, size: 16, color: AppColors.secondarySurface),
                      SizedBox(width: 4),
                      Text('REGISTRO SEGURO 100% BOLIVIANO', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.secondarySurface)),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                const Text('Crea tu cuenta en Jast', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                const SizedBox(height: 4),
                const Text(
                  AppFeatures.paymentsEnabled
                      ? 'Compra con pago QR protegido y entrega de Jast, o abre tu tienda y vende en toda Bolivia.'
                      : 'Encuentra productos de tiendas de toda Bolivia, conversa con el vendedor y coordina la entrega por chat, o abre tu tienda y vende.',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                ),
                
                const SizedBox(height: AppSpacing.lg),
                // Banner
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(AppRadius.lg), boxShadow: [BoxShadow(color: AppColors.shadow.withValues(alpha: 0.05), blurRadius: 4)]),
                  child: Row(
                    children: [
                      Container(width: 48, height: 48, decoration: BoxDecoration(color: AppColors.primaryLight, shape: BoxShape.circle), child: const Icon(Icons.bolt, color: AppColors.primary)),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppFeatures.paymentsEnabled
                                  ? 'Compra protegida'
                                  : identityRequired ? 'Vendedores verificados' : 'Tiendas de Bolivia',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                            Text(
                              AppFeatures.paymentsEnabled
                                  ? 'Tu pago queda en custodia hasta que recibes el pedido'
                                  : !identityRequired ? 'Compra o abre tu propia tienda' : 'Las tiendas verifican su identidad antes de vender',
                              style: TextStyle(color: AppColors.textSecondary, fontSize: 11),
                            ),
                          ],
                        ),
                      )
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),

                // Form
                Text('Tu nombre', style: Theme.of(context).textTheme.labelMedium),
                const SizedBox(height: 4),
                CustomTextInput(
                  controller: _nameController,
                  hintText: 'Daniela Rojas',
                  prefixIcon: Icons.person_outline,
                  validator: validateDisplayName,
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 4, bottom: AppSpacing.md),
                  child: Text(
                    'Es lo que verán las tiendas en el chat y en tus pedidos. Si lo dejas vacío usamos tu correo.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                  ),
                ),

                const Text('Correo electrónico *', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                const SizedBox(height: 4),
                CustomTextInput(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  hintText: 'mateo.bolivia@gmail.com',
                  prefixIcon: Icons.mail,
                  validator: (val) {
                    if (val == null || val.isEmpty) return 'Requerido';
                    if (!val.contains('@')) return 'Correo no válido';
                    return null;
                  },
                ),
                const Padding(
                  padding: EdgeInsets.only(top: 4, bottom: AppSpacing.md),
                  child: Text('Para recuperar tu contraseña y recibir avisos de tu cuenta', style: TextStyle(fontSize: 10, color: AppColors.textSecondary)),
                ),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: const [
                    Text('Número de celular *', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                    Text('Entel / Tigo / Viva', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 10, color: AppColors.textSecondary)),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                      decoration: BoxDecoration(color: AppColors.surfaceContainerLow, borderRadius: BorderRadius.circular(AppRadius.xl)),
                      child: const Row(children: [Text('🇧🇴 +591', style: TextStyle(fontWeight: FontWeight.bold))]),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: CustomTextInput(
                        controller: _phoneController,
                        hintText: '70123456',
                        prefixIcon: Icons.smartphone,
                        keyboardType: TextInputType.phone,
                        inputFormatters: const [BolivianPhoneFormatter()],
                        validator: (val) {
                          final v = val?.trim() ?? '';
                          if (v.isEmpty) return 'Requerido';
                          if (!RegExp(r'^[567]\d{7}$').hasMatch(v)) return 'Celular boliviano de 8 dígitos';
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const Padding(
                  padding: EdgeInsets.only(top: 4, bottom: AppSpacing.md),
                  child: Text('Con este número inicias sesión en Jast', style: TextStyle(fontSize: 10, color: AppColors.textSecondary)),
                ),

                const Text('Contraseña segura *', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                const SizedBox(height: 4),
                CustomTextInput(
                  controller: _passwordController,
                  hintText: 'Mínimo 8 caracteres',
                  prefixIcon: Icons.lock,
                  obscureText: true,
                  validator: validateStrongPassword,
                ),
                const Padding(
                  padding: EdgeInsets.only(top: 4),
                  child: Text('Mayúsculas, minúsculas y al menos un número o símbolo', style: TextStyle(fontSize: 10, color: AppColors.textSecondary)),
                ),
                const SizedBox(height: AppSpacing.lg),

                // Seller Toggle
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(AppRadius.lg), boxShadow: [BoxShadow(color: AppColors.shadow.withValues(alpha: 0.05), blurRadius: 4)]),
                  child: Column(
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 24, height: 24,
                            child: Checkbox(value: _quieroVender, activeColor: AppColors.primary, onChanged: (v) => setState(() => _quieroVender = v ?? false)),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Text('Quiero vender en Jast', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                    const SizedBox(width: 4),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                                      decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(AppRadius.sm)),
                                      child: const Text('Empresas & Tiendas', style: TextStyle(fontSize: 8, color: AppColors.primary)),
                                    ),
                                  ],
                                ),
                                const Text(
                                  AppFeatures.paymentsEnabled
                                      ? 'Habilita tu tienda, publica tu catálogo y cobra por QR: Jast te paga al confirmarse la entrega.'
                                      : 'Habilita tu tienda, publica tu catálogo, haz lives y atiende a tus compradores por chat.',
                                  style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (_quieroVender) ...[
                        const SizedBox(height: AppSpacing.md),
                        Container(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          decoration: BoxDecoration(color: AppColors.surfaceContainerLow, borderRadius: BorderRadius.circular(AppRadius.md)),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.badge, size: 16, color: AppColors.primary),
                                  SizedBox(width: 4),
                                  Text(identityRequired ? 'Verificación de Negocio Boliviano' : 'Datos del vendedor', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary, fontSize: 12)),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              const Text('Cédula de Identidad (C.I.) *', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11)),
                              const SizedBox(height: 4),
                              CustomTextInput(
                                controller: _ciController,
                                hintText: 'Ej. 8492041',
                                validator: (val) => !_quieroVender ? null : (val == null || val.trim().isEmpty) ? 'Requerido para vender' : RegExp(r'^\d{5,12}([- ]?[A-Za-z0-9]{1,3})?$').hasMatch(val.trim()) ? null : 'Número de carnet inválido',
                              ),
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  !identityRequired
                                      ? 'Después configurarás el nombre y la ciudad de tu tienda.'
                                      : AppFeatures.paymentsEnabled
                                      ? 'Después configurarás tu tienda (nombre, ciudad), verificarás tu carnet y agregarás tu cuenta bancaria.'
                                      : 'Después configurarás tu tienda (nombre, ciudad) y verificarás tu carnet.',
                                  style: TextStyle(fontSize: 10, color: AppColors.textSecondary),
                                ),
                              ),
                            ],
                          ),
                        )
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 24, height: 24,
                      child: Checkbox(
                        key: const ValueKey('register-terms-checkbox'),
                        value: _termsCheck,
                        activeColor: AppColors.primary,
                        onChanged: (value) => setState(() => _termsCheck = value ?? false),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text.rich(
                        TextSpan(children: [
                          const TextSpan(text: 'Acepto los '),
                          WidgetSpan(
                            child: _legalLink(
                              context,
                              LegalLink.terms,
                              label: 'Términos y condiciones',
                            ),
                          ),
                        ]),
                        style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 24, height: 24,
                      child: Checkbox(
                        key: const ValueKey('register-privacy-checkbox'),
                        value: _privacyCheck,
                        activeColor: AppColors.primary,
                        onChanged: (value) => setState(() => _privacyCheck = value ?? false),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text.rich(
                        TextSpan(children: [
                          const TextSpan(text: 'Acepto la '),
                          WidgetSpan(child: _legalLink(context, LegalLink.privacy)),
                        ]),
                        style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),

                PrimaryButton(
                  text: 'Crear mi cuenta',
                  isLoading: _submitting,
                  onPressed: _submitting ? null : _submit,
                ),
                const SizedBox(height: AppSpacing.md),
                Center(
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Text('¿Ya tienes una cuenta registrada? ', textAlign: TextAlign.center),
                      JotaPressable(
                        onTap: () {
                          if (widget.inModal) {
                            Navigator.of(context).pushReplacement(authModalRoute());
                          } else {
                            final from = GoRouterState.of(context).uri.queryParameters['from'];
                            context.go(from == null ? '/auth/login' : '/auth/login?from=${Uri.encodeComponent(from)}');
                          }
                        },
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text('Iniciar Sesión', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
                            ),
                            Icon(Icons.login, size: 16, color: AppColors.primary),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(color: AppColors.surfaceContainerLow, borderRadius: BorderRadius.circular(AppRadius.lg)),
                  child: Row(
                    children: [
                      const Icon(Icons.qr_code_2, size: 32, color: AppColors.primary),
                      const SizedBox(width: AppSpacing.sm),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppFeatures.paymentsEnabled
                                  ? 'Pago seguro con QR'
                                  : 'Coordina por chat',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                            Text(
                              AppFeatures.paymentsEnabled
                                  ? 'Desde la app de tu banco, con un solo QR por compra'
                                  : 'Acuerda el pago y la entrega directamente con el vendedor',
                              style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.lock, color: AppColors.textSecondary, size: 20),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
