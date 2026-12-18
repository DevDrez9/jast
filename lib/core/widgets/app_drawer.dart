import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/catalog/presentation/models/catalog_mock_data.dart';
import '../app/app_restart.dart';
import '../auth/auth_provider.dart';
import '../auth/auth_state.dart';
import '../config/app_env.dart';
import '../config/app_features.dart';
import '../constants/app_enums.dart';
import '../providers/store_provider.dart';
import '../realtime/socket_service.dart';
import '../storage/storage_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import '../utils/status_labels.dart';
import 'sell_on_jast.dart';
import 'status_badge.dart';

/// Menú ☰ de la app (pestañas principales y login).
///
/// Lo importante está arriba: el switch **Modo demo**. Encendido, la app usa
/// datos de ejemplo; apagado, consume el backend en el servidor elegido.
/// Cambiarlo cierra la sesión y reinicia la app.
class AppDrawer extends ConsumerWidget {
  const AppDrawer({super.key});

  Future<void> _setDemo(BuildContext context, WidgetRef ref, bool demo) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(demo ? '¿Activar el modo demo?' : '¿Conectar al servidor?'),
        content: Text(
          demo
              ? 'La app usará datos de ejemplo y no hará peticiones al backend. Se cerrará tu sesión y la app se reiniciará.'
              : 'La app consumirá el backend en ${AppEnv.apiUrl}. Se cerrará tu sesión y la app se reiniciará: entra con una cuenta del servidor.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancelar')),
          TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: Text(demo ? 'Activar demo' : 'Conectar')),
        ],
      ),
    );
    if (ok != true) return;
    await _applyAndRestart(ref, demo: demo);
  }

  Future<void> _editServer(BuildContext context, WidgetRef ref) async {
    final url = await showDialog<String>(
      context: context,
      builder: (ctx) => _ServerDialog(initial: AppEnv.apiUrl),
    );
    if (url == null || url == AppEnv.apiUrl) return;
    await _applyAndRestart(ref, demo: AppEnv.isDemo, apiUrl: url);
  }

  /// Guarda el modo, borra la sesión local y crea un contenedor de Riverpod
  /// nuevo: cada provider vuelve a leer `AppEnv`.
  static Future<void> _applyAndRestart(WidgetRef ref, {required bool demo, String? apiUrl}) async {
    HapticFeedback.mediumImpact();
    final prefs = ref.read(sharedPreferencesProvider);
    final secure = ref.read(secureStorageServiceProvider);
    await AppEnv.save(prefs, demo: demo, apiUrl: apiUrl);
    await secure.deleteToken();
    await secure.deleteTemp2faToken();
    Session.clear();
    CatalogMockData.resetSession();
    AppRestart.restart();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final user = auth is AuthAuthenticated ? auth : null;
    final store = user?.activeRole == AppRole.seller ? ref.watch(storeProfileProvider) : null;
    final photo = (store == null ? user?.profilePictureUrl : store.logoUrl)?.trim() ?? '';
    final avatarName = store?.storeName.trim() ?? user?.name ?? '';
    final deliveryEnabled = ref.watch(AppFeatures.deliveryEnabled);
    final activeRole = user?.activeRole;
    final displayRole = !deliveryEnabled &&
            (activeRole == AppRole.delivery || activeRole == AppRole.warehouseOperator)
        ? AppRole.buyer
        : activeRole;
    final demo = AppEnv.isDemo;
    final textTheme = Theme.of(context).textTheme;
    final socket = AppEnv.allowDemo && AppEnv.useApi ? ref.watch(socketStatusProvider) : SocketStatus.off;

    void go(String path) {
      Navigator.of(context).pop();
      context.push(path);
    }

    return Drawer(
      backgroundColor: AppColors.surface,
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            // ── Cabecera ────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.margin, AppSpacing.xl, AppSpacing.margin, AppSpacing.lg),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    foregroundImage: photo.isEmpty ? null : NetworkImage(photo),
                    onForegroundImageError: photo.isEmpty ? null : (_, _) {},
                    backgroundColor: AppColors.primaryLight,
                    child: Text(
                      avatarName.isEmpty ? 'J' : avatarName.characters.first.toUpperCase(),
                      style: textTheme.titleLarge?.copyWith(color: AppColors.primaryDark),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(avatarName.isEmpty ? 'Jast' : avatarName, style: textTheme.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                        const SizedBox(height: 2),
                        Text(
                          displayRole == null ? 'Sin sesión' : 'Modo ${displayRole.label.toLowerCase()}',
                          style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),

            if (canShowSellerInvitation(auth))
              Padding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: Material(
                  color: AppColors.primaryDark,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    iconColor: Colors.white,
                    textColor: Colors.white,
                    leading: const Icon(Icons.storefront_outlined),
                    title: const Text('Vender en Jast'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => go(sellerSignupRoute),
                  ),
                ),
              ),

            // ── Conexión ────────────────────────────────────────────
            if (AppEnv.allowDemo) ...[
              const _SectionLabel('Conexión'),
              SwitchListTile(
                secondary: Icon(demo ? Icons.science_outlined : Icons.cloud_done_outlined),
                title: const Text('Modo demo'),
                subtitle: Text(demo ? 'Datos de ejemplo, sin internet' : 'Consumiendo el backend'),
                value: demo,
                onChanged: (v) => _setDemo(context, ref, v),
              ),
              if (!demo) ...[
                ListTile(
                  leading: const Icon(Icons.dns_outlined),
                  title: const Text('Servidor'),
                  subtitle: Text(AppEnv.apiUrl, style: AppTypography.mono.copyWith(color: AppColors.textSecondary), maxLines: 2),
                  trailing: const Icon(Icons.edit_outlined, size: 20),
                  onTap: () => _editServer(context, ref),
                ),
                const _HealthTile(),
                ListTile(
                  leading: const Icon(Icons.bolt_outlined),
                  title: const Text('Tiempo real'),
                  subtitle: Text(socket.label),
                  trailing: StatusBadge(text: socket.badge, type: socket.badgeType),
                ),
              ],
            ],
            // Visitante: la cuenta se pide recién para comprar o vender.
            if (user == null) ...[
              const Divider(height: 1),
              if (AppFeatures.livesEnabled)
              ListTile(
                leading: const Icon(Icons.live_tv_outlined),
                title: const Text('Lives'),
                onTap: () => go('/lives'),
              ),
              ListTile(
                leading: const Icon(Icons.login, color: AppColors.primary),
                title: const Text('Iniciar sesión'),
                subtitle: const Text('Para comprar, vender o ver tus pedidos'),
                onTap: () {
                  Navigator.of(context).pop();
                  context.go('/auth/login');
                },
              ),
              ListTile(
                leading: const Icon(Icons.person_add_alt_1_outlined),
                title: const Text('Crear una cuenta'),
                onTap: () {
                  Navigator.of(context).pop();
                  context.go('/auth/register');
                },
              ),
            ],
            if (user != null) ...[
              const Divider(height: 1),
              const _SectionLabel('Accesos'),
              ListTile(
                leading: const Icon(Icons.notifications_outlined),
                title: const Text('Notificaciones'),
                onTap: () => go('/notifications'),
              ),
              ListTile(
                leading: const Icon(Icons.person_outline),
                title: const Text('Mis datos'),
                onTap: () => go('/account/data'),
              ),
              ListTile(
                leading: const Icon(Icons.support_agent_outlined),
                title: const Text('Ayuda y reclamos'),
                onTap: () => go('/support'),
              ),
              if (user.isAdmin || demo)
                ListTile(
                  leading: const Icon(Icons.admin_panel_settings_outlined),
                  title: const Text('Panel de administración'),
                  onTap: () => go('/admin'),
                ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.logout, color: AppColors.errorDark),
                title: Text('Cerrar sesión', style: textTheme.bodyLarge?.copyWith(color: AppColors.errorDark)),
                // Igual que en «Mi perfil»: antes desde el menú se cerraba
                // sin preguntar.
                onTap: () async {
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
                  if (ok != true || !context.mounted) return;
                  Navigator.of(context).pop();
                  ref.read(authProvider.notifier).logout();
                },
              ),
            ],
            // Las cuentas del seed solo en modo demo o en depuración: no en la
            // build de testers.
            if (AppEnv.allowDemo && (demo || kDebugMode))
            Padding(
              padding: const EdgeInsets.all(AppSpacing.margin),
              child: Text(
                demo
                    ? 'En modo demo puedes entrar con cualquier celular. 70000001 admin, 70000003 tienda, 70000006 repartidor prioritario, '
                        '70000007 repartidor estándar (rutas), 70000009 operador del depósito.'
                    : 'Cuentas de prueba del servidor: seed de carga desde +59179900001 (una por rol) y seed base +59170000001 a +59170000009. Contraseña del seed.',
                style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(AppSpacing.margin, AppSpacing.lg, AppSpacing.margin, AppSpacing.xs),
        child: Text(text, style: Theme.of(context).textTheme.labelLarge?.copyWith(color: AppColors.textTertiary)),
      );
}

/// `GET /health` con un Dio propio (funciona sin sesión).
class _HealthTile extends StatefulWidget {
  const _HealthTile();

  @override
  State<_HealthTile> createState() => _HealthTileState();
}

class _HealthTileState extends State<_HealthTile> {
  bool _loading = false;
  String? _result;
  bool? _ok;

  Future<void> _check() async {
    setState(() {
      _loading = true;
      _result = null;
    });
    final watch = Stopwatch()..start();
    try {
      final dio = Dio(BaseOptions(
        baseUrl: AppEnv.apiUrl,
        connectTimeout: const Duration(seconds: 8),
        receiveTimeout: const Duration(seconds: 8),
        headers: const {'X-Tunnel-Skip-AntiPhishing-Page': 'true'},
      ));
      await dio.get<dynamic>('/health');
      watch.stop();
      _ok = true;
      _result = 'En línea · ${watch.elapsedMilliseconds} ms';
    } on DioException catch (e) {
      _ok = false;
      _result = e.response != null ? 'Respondió ${e.response!.statusCode}' : 'Sin conexión con el servidor';
    } catch (_) {
      _ok = false;
      _result = 'Sin conexión con el servidor';
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) => ListTile(
        leading: const Icon(Icons.network_check_outlined),
        title: const Text('Probar conexión'),
        subtitle: _result == null ? null : Text(_result!, style: TextStyle(color: _ok == true ? AppColors.successDark : AppColors.errorDark)),
        trailing: _loading
            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
            : const Icon(Icons.chevron_right),
        onTap: _loading ? null : _check,
      );
}

class _ServerDialog extends StatefulWidget {
  const _ServerDialog({required this.initial});
  final String initial;

  @override
  State<_ServerDialog> createState() => _ServerDialogState();
}

class _ServerDialogState extends State<_ServerDialog> {
  late final _controller = TextEditingController(text: widget.initial);
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final url = AppEnv.normalizeUrl(_controller.text);
    if (url == null) {
      setState(() => _error = 'Escribe una dirección válida, por ejemplo https://mi-tunel.devtunnels.ms');
      return;
    }
    Navigator.of(context).pop(url);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Servidor de la API'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _controller,
              keyboardType: TextInputType.url,
              autocorrect: false,
              decoration: InputDecoration(labelText: 'Dirección', errorText: _error, errorMaxLines: 3),
              onSubmitted: (_) => _save(),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Puerto 4000, sin /api. Emulador Android: http://10.0.2.2:4000',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
            ),
            TextButton(
              onPressed: () => _controller.text = AppEnv.defaultApiUrl,
              child: const Text('Usar el predeterminado'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancelar')),
          TextButton(onPressed: _save, child: const Text('Guardar y reiniciar')),
        ],
      );
}
