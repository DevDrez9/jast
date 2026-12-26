import '../cart_checkout/presentation/screens/pending_handoff_screen.dart';
import '../../core/config/app_features.dart';
import 'package:flutter/material.dart';
import '../catalog/presentation/screens/store_payment_qr_screen.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/auth/auth_provider.dart';
import '../../core/auth/auth_state.dart';
import '../../core/constants/app_enums.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/status_labels.dart';
import '../../core/widgets/status_badge.dart';
import '../../core/providers/store_provider.dart';
import '../../core/providers/admin_provider.dart';
import '../../core/router/video_links.dart';
import '../../core/widgets/app_drawer.dart';
import '../../core/config/app_env.dart';
import '../catalog/presentation/models/catalog_mock_data.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/legal_links.dart';
import '../../core/widgets/sell_on_jast.dart';
import 'blocked_users_screen.dart';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import '../../core/network/storage_repository.dart';
import '../../core/error/app_exception.dart';
import '../catalog/presentation/screens/store_banner_crop_screen.dart';
import '../support/presentation/support_whatsapp.dart';
import '../videos/data/videos_repository.dart';

/// Perfil: datos del usuario, modo (comprar / mi tienda / encargado /
/// repartidor) y accesos por rol. Con «Modo pruebas» se ven todas las
/// herramientas aunque el usuario no tenga esos roles.
class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Cerrar sesión?'),
        content: const Text('Tendrás que ingresar tu celular y contraseña para volver a entrar.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancelar')),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.errorDark),
            child: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );
    if (ok == true) ref.read(authProvider.notifier).logout();
  }


  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final user = auth is AuthAuthenticated ? auth : null;
    final isSellerMode = user?.activeRole == AppRole.seller;
    final userId = AppEnv.useMock
        ? MockVideosRepository.demoUserId
        : ref.watch(sessionScopeProvider);
    final canSell = user?.isSeller ?? false;
    final textTheme = Theme.of(context).textTheme;
    final whatsapp = ref.watch(supportWhatsappUriProvider);
    // «Modo pruebas» (cambiar de rol sin tenerlo, botones «Simular…») solo
    // existe en el modo demo: con el servidor cada rol sale de `/users/me`.
    final demo = AppEnv.isDemo;
    final testTools = demo && ref.watch(testToolsEnabledProvider);
    final showInternal = testTools || (user?.isAdmin ?? false);
    final deliveryEnabled = ref.watch(AppFeatures.deliveryEnabled);
    final modes = (testTools
        ? const [AppRole.buyer, AppRole.seller, AppRole.storeManager, AppRole.delivery]
        : (user?.availableModes ?? const <AppRole>[])).where((role) =>
        deliveryEnabled || (role != AppRole.delivery && role != AppRole.warehouseOperator)).toList();

    return Scaffold(
      drawer: const AppDrawer(),
      appBar: AppBar(title: const Text('Mi perfil')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: AppSpacing.bottomNavClearance),
        children: [
          if (canShowSellerInvitation(auth)) const SellOnJastCard(),
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.all(AppSpacing.margin),
            child: Row(
              children: [
                _ProfilePhoto(user: user, asStore: isSellerMode),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(isSellerMode ? ref.watch(storeProfileProvider).storeName : user?.name ?? 'Invitado', style: textTheme.headlineMedium),
                      if (isSellerMode || user?.activeRole == AppRole.buyer)
                        Text(
                          isSellerMode ? 'Este logo lo ven tus clientes' : 'Esta foto la ven las tiendas',
                          style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                        ),
                      const SizedBox(height: 2),
                      Text(
                        formatBoPhone(user?.phone),
                        style: textTheme.bodyMedium?.copyWith(color: AppColors.textTertiary),
                      ),
                    ],
                  ),
                ),
                if (user != null && user.isSeller &&
                  (user.kycStatus == KycStatus.approved || ref.watch(AppFeatures.sellerIdentityRequired)))
                StatusBadge.kyc(user.kycStatus),
              ],
            ),
          ),
          if (canSell)
            ListTile(
              title: Text('Perfil de comprador · ${user?.name ?? ''}'),
              trailing: const Icon(Icons.edit_outlined),
              onTap: () => context.push('/account/data'),
            ),
          if (AppFeatures.paymentsEnabled && user?.activeRole == AppRole.buyer)
            Padding(
              padding: const EdgeInsets.all(AppSpacing.margin),
              child: Card(
                margin: EdgeInsets.zero,
                color: AppColors.primaryLight,
                child: ListTile(
                  leading: const Icon(Icons.shopping_bag_outlined, color: AppColors.primaryDark),
                  title: const Text('Mis compras'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/purchases'),
                ),
              ),
            ),
          if (AppFeatures.paymentsEnabled) const PendingHandoffShortcut(),
          if (user != null)
            _Section(
              children: [
                _Tile(
                  icon: Icons.storefront_outlined,
                  title: 'Tiendas que sigo',
                  subtitle: 'Sus lives y videos están en Lives, pestaña Siguiendo',
                  onTap: () => context.push('/account/following'),
                ),
                if (!isSellerMode && user?.isAdmin != true && userId != null && userId.isNotEmpty)
                  _Tile(
                    icon: Icons.person_pin_outlined,
                    title: 'Mi perfil de videos',
                    subtitle: 'Así te ven los demás. Compártelo con un enlace o QR',
                    onTap: () => context.push(videoAuthorLocation(userId)),
                  ),
                if (!isSellerMode)
                  _Tile(
                    icon: Icons.video_library_outlined,
                    title: 'Mis videos',
                    onTap: () => context.push('/store/videos'),
                  ),
              ],
            ),
          if (modes.length > 1)
            _Section(
              title: 'Modo',
              children: [
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      for (final m in modes)
                        ChoiceChip(
                          label: Text(m.label),
                          selected: user?.activeRole == m,
                          onSelected: (_) {
                            HapticFeedback.selectionClick();
                            ref.read(authProvider.notifier).setRole(m);
                          },
                        ),
                    ],
                  ),
                ),
              ],
            ),
          if (isSellerMode)
            _Section(
              title: 'Mi tienda',
              children: [
                _Tile(
                  icon: Icons.storefront_outlined,
                  title: 'Perfil de la tienda',
                  subtitle: deliveryEnabled ? 'Datos, ubicación de recojo y respuesta automática' : 'Datos y respuesta automática',
                  onTap: () => context.push('/store/profile'),
                ),
                _Tile(icon: Icons.inventory_2_outlined, title: 'Mis productos', onTap: () => context.push('/store')),
                _Tile(icon: Icons.local_offer_outlined, title: 'Ofertas', onTap: () => context.push('/offers')),
                if (AppFeatures.paymentsEnabled)
                _Tile(icon: Icons.campaign_outlined, title: 'Destacados', subtitle: 'Aparece primero en la portada', onTap: () => context.push('/store/featured')),
                _Tile(icon: Icons.groups_outlined, title: 'Encargados', subtitle: 'Hasta 4 personas para el chat y los pedidos', onTap: () => context.push('/store/staff')),
                if (AppFeatures.paymentsEnabled)
                _Tile(icon: Icons.payments_outlined, title: 'Mis cobros', onTap: () => context.push('/store/payments')),
                _Tile(
                  icon: Icons.qr_code_outlined,
                  title: 'QR de cobro',
                  onTap: () => context.push(StorePaymentQrScreen.route),
                ),
                if (AppFeatures.paymentsEnabled)
                  _Tile(icon: Icons.account_balance_outlined, title: 'Datos bancarios', onTap: () => context.push('/store/bank-details')),
                if (AppFeatures.paymentsEnabled)
                _Tile(
                  icon: Icons.workspace_premium_outlined,
                  title: 'Mi plan',
                  subtitle: 'Plan actual: ${ref.watch(storePlanProvider).label} · comisión ${_percent(ref.watch(storePlanProvider).commission)}',
                  onTap: () => context.push('/subscriptions/mine'),
                ),
                if (AppFeatures.paymentsEnabled)
                _Tile(
                  icon: Icons.local_fire_department_outlined,
                  title: 'Destacados de premio',
                  subtitle: 'Gratis cada cierto número de ventas',
                  onTap: () => context.push('/store/featured-credits'),
                ),
                if (AppFeatures.paymentsEnabled)
                  _Tile(icon: Icons.insights_outlined, title: 'Ganancias', subtitle: 'Reporte de ventas, costos y comisión', onTap: () => context.push('/store/earnings')),
                _Tile(icon: Icons.public_outlined, title: 'Ver mi tienda pública', onTap: () => context.push('/store-profile/${CatalogMockData.currentSellerId}')),
              ],
            ),
          _Section(
            title: 'Mi cuenta',
            children: [
              _Tile(
                icon: Icons.person_outline,
                title: 'Mis datos',
                subtitle: 'Nombre, correo, celular y contraseña',
                onTap: () => context.push('/account/data'),
              ),
              if (deliveryEnabled)
              _Tile(icon: Icons.location_on_outlined, title: 'Mis direcciones', subtitle: 'Dónde recibes tus pedidos', onTap: () => context.push('/account/addresses')),
              _Tile(icon: Icons.star_outline_rounded, title: 'Mis reseñas', onTap: () => context.push('/reviews/my-reviews')),
              _Tile(icon: Icons.notifications_none, title: 'Notificaciones', onTap: () => context.push('/notifications')),
              // KYC y 2FA solo aplican a vendedores en el backend.
              if (canSell && ref.watch(AppFeatures.sellerIdentityRequired))
              _Tile(
                icon: Icons.verified_user_outlined,
                title: 'Verificar identidad',
                subtitle: user?.kycStatus.label,
                onTap: () => context.push('/auth/kyc'),
              ),
              if (canSell)
              _Tile(
                icon: Icons.security_outlined,
                title: 'Verificación en 2 pasos',
                subtitle: (user?.twoFactorEnabled ?? false) ? 'Activada' : 'Desactivada',
                onTap: () => context.push('/auth/enable-2fa'),
              ),
              _Tile(icon: Icons.privacy_tip_outlined, title: 'Privacidad', onTap: () => context.push('/auth/privacy')),
              if (user != null)
                _Tile(
                  icon: Icons.block_outlined,
                  title: 'Usuarios bloqueados',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const BlockedUsersScreen()),
                  ),
                ),
              for (final link in LegalLink.values)
                _Tile(icon: Icons.open_in_new, title: link.label, onTap: () => link.open(context)),
            ],
          ),
          _Section(
            title: 'Ayuda',
            children: [
              if (whatsapp != null)
                _Tile(
                  icon: Icons.chat_outlined,
                  title: supportWhatsappLabel,
                  onTap: () => openSupportWhatsapp(context, whatsapp),
                ),
              _Tile(icon: Icons.support_agent_outlined, title: 'Reportar un problema con un pedido', onTap: () => context.push('/support/report')),
              _Tile(
                icon: Icons.help_outline,
                title: 'Otro problema',
                subtitle: deliveryEnabled ? 'Cuenta, cobros, solicitud de repartidor u otra consulta' : 'Cuenta u otra consulta',
                onTap: () => context.push('/support/report?kind=general'),
              ),
              _Tile(
                icon: Icons.fact_check_outlined,
                title: 'Mis reclamos',
                subtitle: 'Estado y respuesta de tus disputas y reportes',
                onTap: () => context.push('/support/mine'),
              ),
              if (AppFeatures.paymentsEnabled)
              _Tile(
                icon: Icons.receipt_long_outlined,
                title: 'Pagué un QR que venció',
                subtitle: 'Repórtalo y lo verificamos',
                onTap: () => context.push('/payments/report'),
              ),
            ],
          ),
          if (showInternal)
            _Section(
              title: 'Herramientas internas',
              children: [
                _Tile(icon: Icons.admin_panel_settings_outlined, title: 'Panel de administración', onTap: () => context.push('/admin')),
                if (testTools) ...[
                  if (deliveryEnabled)
                  _Tile(
                    icon: Icons.two_wheeler_outlined,
                    title: 'Panel de repartidor',
                    onTap: () => ref.read(authProvider.notifier).setRole(AppRole.delivery),
                  ),
                  _Tile(
                    icon: Icons.support_agent_outlined,
                    title: 'Panel de encargado',
                    onTap: () => ref.read(authProvider.notifier).setRole(AppRole.storeManager),
                  ),
                ],
                _Tile(icon: Icons.confirmation_number_outlined, title: 'Tickets de soporte', onTap: () => context.push('/support/admin/dashboard')),
              ],
            ),
          if (demo)
          _Section(
            children: [
              SwitchListTile(
                value: testTools,
                onChanged: (v) => ref.read(testToolsEnabledProvider.notifier).state = v,
                secondary: const Icon(Icons.science_outlined),
                title: Text('Modo pruebas', style: textTheme.labelLarge),
                subtitle: Text(
                  'Muestra admin, repartidor, encargado y los botones «Simular…». En el login mock (igual que el seed de staging): 70000001 admin, …02 comprador, …03 tienda, …04 encargado, …06 o …07 repartidor La Paz, …08 repartidor Santa Cruz.',
                  style: textTheme.bodySmall,
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.margin, AppSpacing.xl, AppSpacing.margin, 0),
            child: OutlinedButton.icon(
              onPressed: () => _confirmLogout(context, ref),
              style: OutlinedButton.styleFrom(foregroundColor: AppColors.errorDark),
              icon: const Icon(Icons.logout),
              label: const Text('Cerrar sesión'),
            ),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.children, this.title});
  final List<Widget> children;
  final String? title;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (title != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.margin, AppSpacing.xl, AppSpacing.margin, AppSpacing.sm),
            child: Text(
              title!,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(color: AppColors.textTertiary),
            ),
          )
        else
          const SizedBox(height: AppSpacing.md),
        Container(
          width: double.infinity,
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border.symmetric(horizontal: BorderSide(color: AppColors.border)),
          ),
          child: Column(
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0) const Divider(indent: 56),
                children[i],
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.icon, required this.title, this.subtitle, this.onTap});
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return ListTile(
      leading: Icon(icon),
      title: Text(title, style: textTheme.labelLarge),
      subtitle: subtitle == null ? null : Text(subtitle!, style: textTheme.bodySmall),
      trailing: const Icon(Icons.chevron_right, color: AppColors.textDisabled),
      onTap: onTap,
    );
  }
}

/// `2.5` → «2,5 %», `3` → «3 %» (antes se redondeaba 2,5 a «3 %»).
String _percent(double v) =>
    '${v == v.truncateToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1).replaceAll('.', ',')} %';

enum _PhotoAction { camera, gallery, remove }

Uint8List _encodePhoto(Uint8List png) {
  final image = img.decodePng(png)!;
  final square = image.width == 512 && image.height == 512
      ? image
      : img.copyResize(image, width: 512, height: 512);
  return img.encodeJpg(square, quality: 85);
}

class _ProfilePhoto extends ConsumerStatefulWidget {
  const _ProfilePhoto({required this.user, this.asStore = false});
  final bool asStore;
  final AuthAuthenticated? user;

  @override
  ConsumerState<_ProfilePhoto> createState() => _ProfilePhotoState();
}

class _ProfilePhotoState extends ConsumerState<_ProfilePhoto> {
  bool _busy = false;

  Future<void> _change(bool hasPhoto) async {
    final action = await showModalBottomSheet<_PhotoAction>(
      context: context,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Elegir de la galería'),
              onTap: () => Navigator.pop(sheet, _PhotoAction.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Tomar foto'),
              onTap: () => Navigator.pop(sheet, _PhotoAction.camera),
            ),
            if (hasPhoto)
              ListTile(
                leading: const Icon(Icons.delete_outline),
                title: const Text('Quitar foto'),
                onTap: () => Navigator.pop(sheet, _PhotoAction.remove),
              ),
          ],
        ),
      ),
    );
    if (!mounted || action == null) return;
    setState(() => _busy = true);
    try {
      Uint8List? jpeg;
      if (action != _PhotoAction.remove) {
        final file = await pickPhoto(
          source: action == _PhotoAction.camera ? ImageSource.camera : ImageSource.gallery,
          maxHeight: 1600,
        );
        if (file == null || !mounted) return;
        final bytes = await file.readAsBytes();
        final image = await decodeImageFromList(bytes);
        final ratio = image.width / image.height;
        image.dispose();
        if (!mounted) return;
        final crop = await Navigator.of(context).push<Uint8List>(
          MaterialPageRoute(
            builder: (_) => StoreBannerCropScreen(bytes: bytes, imageRatio: ratio, profilePhoto: true),
          ),
        );
        if (crop == null || !mounted) return;
        jpeg = await compute(_encodePhoto, crop);
      }
      if (mounted) await ref.read(authProvider.notifier).updateProfilePhoto(jpeg);
    } catch (error) {
      if (!mounted) return;
      final message = error is AppException && error.statusCode == 429
          ? 'Demasiados intentos. Espera un minuto e inténtalo de nuevo.'
          : 'No se pudo actualizar tu foto. Inténtalo de nuevo.';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.asStore ? ref.watch(storeProfileProvider) : null;
    final name = store?.storeName.trim() ?? widget.user?.name ?? '';
    final url = (store == null ? widget.user?.profilePictureUrl : store.logoUrl)?.trim() ?? '';
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: AppColors.primaryLight,
              foregroundImage: url.isEmpty ? null : NetworkImage(url),
              onForegroundImageError: url.isEmpty ? null : (_, _) {},
              child: Text(
                name.isEmpty ? '?' : name.characters.first.toUpperCase(),
                style: Theme.of(context).textTheme.headlineLarge?.copyWith(color: AppColors.primaryDark),
              ),
            ),
            if (_busy && !widget.asStore)
              const Positioned.fill(
                child: CircleAvatar(
                  backgroundColor: AppColors.scrimLight,
                  child: CircularProgressIndicator(semanticsLabel: 'Actualizando foto'),
                ),
              ),
          ],
        ),
        if (widget.asStore)
          TextButton(
            onPressed: () => context.push('/store/profile'),
            child: const Text('Cambiar logo'),
          )
        else if (widget.user != null && AppEnv.useApi)
          TextButton(
            onPressed: _busy ? null : () => _change(url.isNotEmpty),
            child: const Text('Cambiar foto'),
          ),
      ],
    );
  }
}
