import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:jota_store/core/network/dto/lives.dart';
import 'package:jota_store/core/utils/formatters.dart';

import 'admin_lives_data.dart';
import 'admin_lives_widgets.dart';

const _statuses = {
  null: 'Todos',
  'PENDING': 'Pendiente',
  'PROCESSING': 'En proceso',
  'PAID': 'Pagado',
  'FAILED': 'Fallido',
};

String _statusLabel(String status) => _statuses[status] ?? 'Estado desconocido';

class AdminGiftPayoutsScreen extends ConsumerStatefulWidget {
  const AdminGiftPayoutsScreen({super.key});

  @override
  ConsumerState<AdminGiftPayoutsScreen> createState() => _GiftPayoutsState();
}

class _GiftPayoutsState
    extends AdminLivesListState<AdminGiftPayoutsScreen, GiftPayoutsDto> {
  String? _status;
  int _page = 1;

  @override
  Future<GiftPayoutsDto> load() =>
      ref.read(adminLivesDataProvider).payouts(_status, _page);

  Future<void> _detail(GiftPayoutDto payout) async {
    final retry = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(payout.store?.storeName ?? 'Pago de regalo'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                formatAdminBs(payout.amount),
                style: adminAmountStyle(context),
              ),
              Text(_statusLabel(payout.status)),
              Text(
                payout.periodStart != null && payout.periodEnd != null
                    ? 'Periodo · ${formatDate(payout.periodStart!, withYear: true)} al ${formatDate(payout.periodEnd!, withYear: true)}'
                    : 'Periodo sin registro',
              ),
              if (payout.createdAt case final created?)
                Text('Registrado · ${formatDateTime(created.toLocal())}'),
              if (payout.paidAt case final paid?)
                Text('Pagado · ${formatDateTime(paid.toLocal())}'),
              if (payout.status == 'FAILED')
                Text(
                  'Error · ${payout.failureReason ?? 'Sin detalle del error'}',
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cerrar'),
          ),
          if (payout.status == 'FAILED')
            FilledButton(
              onPressed: busy ? null : () => Navigator.pop(context, true),
              child: const Text('Reintentar'),
            ),
        ],
      ),
    );
    if (retry != true || !mounted) return;
    await mutate(() async {
      final result = await ref
          .read(adminLivesDataProvider)
          .retryPayout(payout.id);
      _page = 1;
      return 'Estado del reintento · ${_statusLabel(result.status)}';
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: adminLivesBar(context, 'Pagos de regalos'),
    body: SafeArea(
      child: Column(
        children: [
          adminFilter(
            value: _status,
            options: _statuses,
            onChanged: (value) {
              _status = value;
              _page = 1;
              reload();
            },
          ),
          Expanded(
            child: results(
              (result) => result.data.isEmpty
                  ? adminEmpty(
                      'No hay pagos de regalos',
                      _status == null ? 'Actualizar' : 'Ver todos',
                      () {
                        _status = null;
                        _page = 1;
                        reload();
                      },
                    )
                  : Column(
                      children: [
                        Expanded(
                          child: adminRows([
                            for (final payout in result.data)
                              ListTile(
                                title: Text(
                                  payout.store?.storeName ??
                                      'Tienda sin registro',
                                ),
                                subtitle: Text(_statusLabel(payout.status)),
                                trailing: Text(
                                  formatAdminBs(payout.amount),
                                  style: adminAmountStyle(
                                    context,
                                    compact: true,
                                  ),
                                ),
                                onTap: () => _detail(payout),
                              ),
                          ]),
                        ),
                        if (result.meta.totalPages > 1)
                          adminPageControls(
                            (page: _page, pages: result.meta.totalPages),
                            (page) {
                              _page = page;
                              reload();
                            },
                          ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    ),
  );
}
