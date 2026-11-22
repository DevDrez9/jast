import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:jota_store/core/network/dto/lives.dart';
import 'package:jota_store/core/theme/app_spacing.dart';
import 'package:jota_store/core/widgets/primary_button.dart';

import 'admin_coin_editors.dart';
import 'admin_lives_data.dart';
import 'admin_lives_widgets.dart';

typedef _CoinSettings = ({double value, List<CoinPackageDto> packages});

class AdminCoinsScreen extends ConsumerStatefulWidget {
  const AdminCoinsScreen({super.key});

  @override
  ConsumerState<AdminCoinsScreen> createState() => _CoinsState();
}

class _CoinsState extends AdminLivesListState<AdminCoinsScreen, _CoinSettings> {
  @override
  Future<_CoinSettings> load() async {
    final data = ref.read(adminLivesDataProvider);
    final (catalog, packages) = await (data.gifts(), data.packages()).wait;
    return (value: catalog.coinValueBs, packages: packages);
  }

  Future<void> _open(Widget editor) async {
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => editor),
    );
    if (!mounted || result == null) return;
    reload();
    adminLivesNotice(context, result);
  }

  Future<void> _delete(CoinPackageDto package) async {
    final confirmed = await confirmAdminLiveAction(
      context,
      title: '¿Eliminar paquete?',
      message: '«${package.name}» se quitará del catálogo de recargas.',
      action: 'Eliminar',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    await mutate(() async {
      await ref.read(adminLivesDataProvider).deletePackage(package.id);
      return 'Paquete eliminado.';
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: adminLivesBar(context, 'Monedas'),
    body: SafeArea(
      child: results(
        (settings) => Column(
          children: [
            ListTile(
              title: const Text('Valor de la moneda'),
              subtitle: Text(
                '100 monedas = ${formatAdminBs(settings.value * 100)}',
                style: adminAmountStyle(context, compact: true),
              ),
              trailing: IconButton(
                tooltip: 'Editar valor de la moneda',
                icon: const Icon(Icons.edit_outlined),
                onPressed: busy
                    ? null
                    : () => _open(AdminCoinValueEditor(value: settings.value)),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.manage_accounts_outlined),
              title: const Text('Ajustar saldo de un usuario'),
              trailing: const Icon(Icons.chevron_right),
              onTap: busy
                  ? null
                  : () => _open(const AdminCoinAdjustmentEditor()),
            ),
            const Divider(height: 1),
            if (settings.packages.isNotEmpty)
              Padding(
                padding: const EdgeInsets.all(AppSpacing.margin),
                child: PrimaryButton(
                  text: 'Crear paquete',
                  onPressed: busy
                      ? null
                      : () => _open(const AdminCoinPackageEditor()),
                ),
              ),
            Expanded(
              child: settings.packages.isEmpty
                  ? adminEmpty(
                      'Todavía no hay paquetes',
                      'Crear paquete',
                      () => _open(const AdminCoinPackageEditor()),
                    )
                  : adminRows([
                      for (final package in settings.packages)
                        ListTile(
                          title: Text(package.name),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${package.coins} monedas · Bono: ${package.bonusCoins}',
                              ),
                              Text(
                                '${formatAdminBs(package.price)} · ${package.isActive ? 'Activo' : 'Inactivo'}',
                                style: adminAmountStyle(context, compact: true),
                              ),
                            ],
                          ),
                          onTap: busy
                              ? null
                              : () => _open(
                                  AdminCoinPackageEditor(package: package),
                                ),
                          trailing: PopupMenuButton<String>(
                            enabled: !busy,
                            tooltip: 'Acciones del paquete',
                            onSelected: (action) => action == 'edit'
                                ? _open(
                                    AdminCoinPackageEditor(package: package),
                                  )
                                : _delete(package),
                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                value: 'edit',
                                child: Text('Editar'),
                              ),
                              PopupMenuItem(
                                value: 'delete',
                                child: Text('Eliminar'),
                              ),
                            ],
                          ),
                        ),
                    ]),
            ),
          ],
        ),
      ),
    ),
  );
}
