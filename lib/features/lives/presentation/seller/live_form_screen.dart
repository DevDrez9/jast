import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/app_env.dart';
import '../../../../core/error/app_exception.dart';
import '../../../../core/network/api/lives_api.dart';
import '../../../../core/network/dto/lives.dart';
import '../../../../core/network/storage_repository.dart';
import '../../../../core/providers/catalog_provider.dart';
import '../../../../core/providers/store_provider.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/error_state.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../catalog/presentation/models/catalog_mock_data.dart';
import '../../../catalog/presentation/models/catalog_models.dart';
import '../../application/lives_providers.dart';
import '../../application/live_programming.dart';
import '../../application/live_discovery.dart';
import 'live_schedule_screen.dart';
import '../../application/seller_live_mock.dart';
import 'live_catalog_screen.dart';
import 'seller_live_access.dart';
import 'seller_live_widgets.dart';

class LiveFormScreen extends ConsumerWidget {
  const LiveFormScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref.watch(activeSellerLiveProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Iniciar live')),
      body: SafeArea(
        child: SellerLiveGate(child: active.when(
          loading: () => const SellerLiveSkeleton(),
          error: (error, _) => ErrorState.fromError(
            error,
            onRetry: () => ref.invalidate(myLivesProvider),
          ),
          data: (live) {
            if (live != null) {
              return Padding(
                padding: const EdgeInsets.all(AppSpacing.margin),
                child: PrimaryButton(
                  text: 'Volver a la transmisión',
                  icon: Icons.videocam_outlined,
                  onPressed: () =>
                      context.pushReplacement(sellerLiveResumePath(ref, live)),
                ),
              );
            }
            return ref
                .watch(loadLiveSellerProducts)
                .when(
                  loading: () => const SellerLiveSkeleton(),
                  error: (error, _) => ErrorState.fromError(
                    error,
                    onRetry: () => ref.invalidate(loadLiveSellerProducts),
                  ),
                  data: (_) =>
                      _LiveForm(products: ref.watch(myProductsProvider)),
                );
          },
        )),
      ),
    );
  }
}

class _LiveForm extends ConsumerStatefulWidget {
  const _LiveForm({required this.products});

  final List<Product> products;

  @override
  ConsumerState<_LiveForm> createState() => _LiveFormState();
}

enum _LiveMode { now, once, recurring }

class _LiveFormState extends ConsumerState<_LiveForm> {
  final _titleField = GlobalKey<FormFieldState<String>>();
  final _selected = <String>{};
  final _prices = <String, String>{};
  final _errors = <String, String>{};
  late final _storeName = ref.read(storeProfileProvider).storeName.trim();
  late final _title = TextEditingController(
    text: _storeName.isEmpty
        ? 'Live de mi tienda'
        : String.fromCharCodes('Live de $_storeName'.runes.take(100)),
  );
  String? _cover;
  LiveDetailDto? _draft;
  bool _uploading = false;
  bool _saving = false;
  _LiveMode _mode = _LiveMode.now;
  DateTime? _scheduledAt;

  Future<void> _pickScheduledAt() async {
    final now = DateTime.now().toUtc().subtract(const Duration(hours: 4));
    final today = DateTime(now.year, now.month, now.day);
    final date = await showDatePicker(context: context, initialDate: today,
      firstDate: today, lastDate: DateTime(now.year + 2, 12, 31));
    if (!mounted || date == null) return;
    final time = await showTimePicker(context: context, initialTime: const TimeOfDay(hour: 20, minute: 0));
    if (!mounted || time == null) return;
    setState(() => _scheduledAt = DateTime.utc(date.year, date.month, date.day, time.hour + 4, time.minute));
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _pickCover() async {
    setState(() => _uploading = true);
    try {
      final url = AppEnv.useMock
          ? ref
                .read(myProductsProvider)
                .map((p) => p.coverImage)
                .whereType<String>()
                .firstOrNull
          : await _uploadCover();
      if (AppEnv.useMock && url == null && mounted) {
        showSellerLiveError(
          context,
          'Agrega un producto con foto para usar su portada en el modo demo.',
        );
      }
      if (mounted && url != null) {
        if (url.isEmpty || url.length > 500) throw const FormatException();
        setState(() => _cover = url);
      }
    } on FormatException {
      if (mounted) {
        showSellerLiveError(context, 'No se recibió una portada válida.');
      }
    } catch (error) {
      if (mounted) showSellerLiveError(context, error);
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<String?> _uploadCover() async {
    final storage = ref.read(storageRepositoryProvider);
    final file = await pickPhoto();
    if (file == null || !mounted) return null;
    if (await file.length() > 5 * 1024 * 1024) {
      if (mounted) {
        showSellerLiveError(context, 'La portada debe pesar hasta 5 MB.');
      }
      return null;
    }
    return storage.upload(file, UploadContext.products);
  }

  Future<void> _save() async {
    if (_saving || _uploading) return;
    final title = _title.text.trim();
    final titleError = _validateTitle(title);
    if (titleError != null) {
      final field = _titleField.currentState;
      if (field != null) {
        field.validate();
      } else {
        showSellerLiveError(context, titleError);
      }
      return;
    }
    if (_mode == _LiveMode.recurring) {
      final saved = await context.push<bool>('/store/lives/schedules/new', extra: title);
      if (mounted && saved == true) context.pushReplacement('/store/lives/schedules');
      return;
    }
    final scheduledAt = _mode == _LiveMode.once ? _scheduledAt : null;
    if (_mode == _LiveMode.once && (scheduledAt == null || !scheduledAt.isAfter(DateTime.now()))) {
      showSellerLiveError(context, 'Elige una fecha y hora futuras.');
      return;
    }
    final products = widget.products.where((p) => _selected.contains(p.id));
    final errors = <String, String>{};
    final items = <LiveCatalogItemDto>[];
    for (final product in products) {
      final value = (_prices[product.id] ?? '').trim();
      final price = double.tryParse(value.replaceAll(',', '.'));
      final error = liveCatalogPriceError(value, product.price);
      if (error != null) errors[product.id] = error;
      items.add(
        LiveCatalogItemDto(
          productId: product.id,
          livePrice: price,
          sortOrder: items.length,
          nullFields: {if (price == null) 'livePrice'},
        ),
      );
    }
    setState(() {
      _errors
        ..clear()
        ..addAll(errors);
    });
    if (errors.isNotEmpty) return;
    if (items.length > 100) {
      showSellerLiveError(context, 'Puedes agregar hasta 100 productos.');
      return;
    }

    setState(() => _saving = true);
    try {
      final List<LiveDto> lives = AppEnv.useMock
          ? [...ref.read(sellerLiveMockProvider).mine]
          : (await ref
                    .read(livesApiProvider)
                    .mine(query: const ListLivesQueryDto(status: 'LIVE')))
                .data;
      if (!mounted) return;
      final active = lives.where((live) => live.status == 'LIVE').firstOrNull;
      if (active != null && _mode == _LiveMode.now) {
        context.pushReplacement(sellerLiveResumePath(ref, active));
        return;
      }

      if (AppEnv.useMock) {
        final mock = ref.read(sellerLiveMockProvider);
        final byId = {for (final product in products) product.id: product};
        final catalog = [
          for (final item in items)
            LiveProductDto(
              productId: item.productId,
              title: byId[item.productId]!.title,
              imageUrl: byId[item.productId]!.coverImage,
              price: byId[item.productId]!.price,
              livePrice: item.livePrice,
              currentPrice: byId[item.productId]!.finalPrice,
              stockAvailable: byId[item.productId]!.stockAvailable,
              purchasable: byId[item.productId]!.canBuy,
              sizes: const [],
              pinned: false,
              sortOrder: item.sortOrder!,
            ),
        ];
        _draft = LiveDetailDto.fromJson({
          'id': _draft?.id ?? mock.newId(),
          'scheduledAt': scheduledAt?.toIso8601String(),
          'title': title,
          'coverUrl': _cover,
          'status': 'SCHEDULED',
          'isOwner': true,
          'store': {
            'id': CatalogMockData.currentSellerId,
            'storeName': _storeName,
          },
          'productsCount': catalog.length,
          'products': catalog.map((product) => product.toJson()).toList(),
        });
        mock.save(_draft!);
      } else {
        final api = ref.read(livesApiProvider);
        final draft = _draft;
        if (draft == null) {
          _draft = await api.create(
            CreateLiveDto(title: title, coverUrl: _cover, scheduledAt: scheduledAt),
          );
        } else if (draft.title != title || draft.coverUrl != _cover || draft.scheduledAt != scheduledAt) {
          _draft = await api.update(
            draft.id,
            UpdateLiveDto(
              title: title,
              coverUrl: _cover,
              scheduledAt: scheduledAt,
              nullFields: {if (_cover == null) 'coverUrl', if (scheduledAt == null) 'scheduledAt'},
            ),
          );
        }
        await api.setCatalog(_draft!.id, SetLiveCatalogDto(items: items));
      }

      if (!mounted) return;
      final id = _draft!.id;
      ref.invalidate(liveDetailProvider(id));
      ref.invalidate(myLivesProvider);
      ref.invalidate(storeUpcomingLivesProvider);
      context.pushReplacement(scheduledAt == null ? '/store/lives/$id/prepare' : '/store/lives');
    } catch (error) {
      if (!mounted) return;
      if (ref.read(captureLiveEligibilityProvider)(error)) return;
      if (error is AppException && error.statusCode == 409) {
        ref.invalidate(myLivesProvider);
      }
      showSellerLiveError(context, error);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.margin),
            children: [
              Wrap(
                spacing: AppSpacing.sm,
                children: [
                  for (final (mode, label) in const [
                    (_LiveMode.now, 'Iniciar ahora'),
                    (_LiveMode.once, 'Programar una vez'),
                    (_LiveMode.recurring, 'Horario recurrente'),
                  ]) ChoiceChip(
                    label: Text(label), selected: _mode == mode,
                    onSelected: _saving || _uploading ? null : (_) => setState(() => _mode = mode),
                  ),
                ],
              ),
              if (_mode == _LiveMode.once)
                ListTile(
                  title: const Text('Fecha y hora de Bolivia'),
                  subtitle: Text(_scheduledAt == null ? 'Elige cuándo empieza' :
                    formatDateTime(_scheduledAt!.subtract(const Duration(hours: 4)))),
                  onTap: _saving ? null : _pickScheduledAt,
                ),
              const Text('Título'),
              TextFormField(
                controller: _title,
                enabled: !_saving,
                maxLength: 100,
                key: _titleField,
                validator: _validateTitle,
              ),
              if (_mode != _LiveMode.recurring) ...[
              const Text('Portada (opcional)'),
              if (_cover != null) AppNetworkImage(url: _cover, height: 136),
              Wrap(
                spacing: AppSpacing.sm,
                children: [
                  OutlinedButton.icon(
                    onPressed: _saving || _uploading ? null : _pickCover,
                    icon: const Icon(Icons.image_outlined),
                    label: Text(
                      _uploading
                          ? 'Subiendo…'
                          : _cover == null
                          ? 'Elegir portada'
                          : 'Cambiar portada',
                    ),
                  ),
                  if (_cover != null)
                    TextButton(
                      onPressed: _saving || _uploading
                          ? null
                          : () => setState(() => _cover = null),
                      child: const Text('Quitar portada'),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Productos del live',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              if (widget.products.isEmpty)
                const Text('Tu tienda todavía no tiene productos.'),
              for (final product in widget.products) _productRow(product),
              ],
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(AppSpacing.margin),
          child: PrimaryButton(
            text: switch (_mode) {
              _LiveMode.now => 'Continuar',
              _LiveMode.once => 'Programar live',
              _LiveMode.recurring => 'Elegir horario',
            },
            isLoading: _saving,
            onPressed: _saving || _uploading ? null : _save,
          ),
        ),
      ],
    );
  }

  String? _validateTitle(String? value) {
    final length = value?.trim().runes.length ?? 0;
    return length < 3 || length > 100
        ? 'Escribe un título de 3 a 100 caracteres.'
        : null;
  }

  Widget _productRow(Product product) {
    final id = product.id;
    final selected = _selected.contains(id);
    return Column(
      key: ValueKey(id),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          secondary: AppNetworkImage(
            url: product.coverImage,
            width: 48,
            height: 48,
          ),
          title: Text(product.title),
          subtitle: Text(
            formatBs(product.price),
            style: sellerLiveNumberStyle(context),
          ),
          value: selected,
          onChanged: _saving
              ? null
              : (checked) => setState(() {
                  if (checked == true) {
                    _selected.add(id);
                  } else {
                    _selected.remove(id);
                    _errors.remove(id);
                  }
                }),
        ),
        if (selected) ...[
          const Text('Precio final en el live (opcional)'),
          TextFormField(
            initialValue: _prices[id],
            enabled: !_saving,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              prefixText: 'Bs ',
              hintText: 'Sin descuento',
              helperText: liveCatalogDiscount(_prices[id] ?? '', product.price),
              errorText: _errors[id],
            ),
            onChanged: (value) => setState(() => _prices[id] = value),
          ),
        ],
        const Divider(),
      ],
    );
  }
}
