import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:jota_store/core/network/dto/lives.dart';
import 'package:jota_store/core/theme/app_colors.dart';
import 'package:jota_store/core/theme/app_spacing.dart';
import 'package:jota_store/core/utils/formatters.dart';

import 'admin_lives_data.dart';
import 'admin_lives_widgets.dart';

class AdminBroadcastsScreen extends ConsumerStatefulWidget {
  const AdminBroadcastsScreen({super.key});

  @override
  ConsumerState<AdminBroadcastsScreen> createState() => _BroadcastsState();
}

class _BroadcastsState
    extends AdminLivesListState<AdminBroadcastsScreen, LiveListDto> {
  final _search = TextEditingController();
  String _query = '';
  String _status = 'LIVE';
  int _page = 1;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Future<LiveListDto> load() =>
      ref.read(adminLivesDataProvider).lives(_status, _query, _page);

  void _find(String value) {
    _query = value.trim();
    _page = 1;
    reload();
  }

  Future<void> _end(LiveDto live) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => _EndLiveDialog(title: live.title),
    );
    if (!mounted || reason == null) return;
    await mutate(() async {
      await ref
          .read(adminLivesDataProvider)
          .end(live.id, EndLiveDto(reason: reason.isEmpty ? null : reason));
      _page = 1;
      return 'Live terminado.';
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: adminLivesBar(context, 'Transmisiones'),
    body: SafeArea(
      child: Column(
        children: [
          adminFilter(
            value: _status,
            options: const {
              'LIVE': 'EN VIVO',
              'SCHEDULED': 'Programados',
              'ENDED': 'Terminados',
            },
            onChanged: (value) {
              _status = value!;
              _page = 1;
              reload();
            },
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.margin),
            child: TextField(
              controller: _search,
              maxLength: 80,
              textInputAction: TextInputAction.search,
              onSubmitted: _find,
              decoration: InputDecoration(
                labelText: 'Buscar por título o tienda',
                counterText: '',
                suffixIcon: IconButton(
                  tooltip: 'Buscar',
                  icon: const Icon(Icons.search),
                  onPressed: () => _find(_search.text),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Expanded(
            child: results(
              (result) => result.data.isEmpty
                  ? adminEmpty(
                      'No hay lives para esta búsqueda',
                      'Limpiar filtros',
                      () {
                        _search.clear();
                        _status = 'LIVE';
                        _find('');
                      },
                    )
                  : Column(
                      children: [
                        Expanded(
                          child: ListView.builder(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.margin,
                            ),
                            itemCount: result.data.length,
                            itemBuilder: (_, i) => _card(result.data[i]),
                          ),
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

  Widget _card(LiveDto live) {
    final start = live.startedAt ?? live.scheduledAt;
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              live.store.storeName,
              style: Theme.of(context).textTheme.labelLarge,
            ),
            Text(live.title, style: Theme.of(context).textTheme.titleMedium),
            Text('${live.viewerCount} espectadores'),
            Text(
              start == null
                  ? 'Inicio sin registro'
                  : 'Inicio · ${formatDateTime(start.toLocal())}',
            ),
            if (live.status == 'LIVE')
              Wrap(
                spacing: AppSpacing.sm,
                children: [
                  TextButton(
                    onPressed: () =>
                        context.push('/lives/${Uri.encodeComponent(live.id)}'),
                    child: const Text('Ver como espectador'),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.error,
                    ),
                    onPressed: busy ? null : () => _end(live),
                    child: const Text('Terminar live'),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _EndLiveDialog extends StatefulWidget {
  const _EndLiveDialog({required this.title});

  final String title;

  @override
  State<_EndLiveDialog> createState() => _EndLiveDialogState();
}

class _EndLiveDialogState extends State<_EndLiveDialog> {
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('¿Terminar live?'),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Se cortará la transmisión «${widget.title}» para todos los espectadores.',
          ),
          const SizedBox(height: AppSpacing.md),
          const Text('Motivo (opcional)'),
          TextField(controller: _reason, maxLength: 200, maxLines: 2),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.error,
          foregroundColor: AppColors.textInverse,
        ),
        onPressed: () => Navigator.pop(context, _reason.text.trim()),
        child: const Text('Terminar live'),
      ),
    ],
  );
}
