import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:jota_store/core/config/app_env.dart';
import 'package:jota_store/core/mock/fixtures/lives_fixtures.dart';
import 'package:jota_store/core/error/app_exception.dart';
import 'package:jota_store/core/network/dto/lives.dart';
import 'package:jota_store/core/network/storage_repository.dart';
import 'package:jota_store/core/theme/app_spacing.dart';
import 'package:jota_store/core/widgets/app_network_image.dart';
import 'package:jota_store/core/widgets/primary_button.dart';

import 'admin_lives_data.dart';
import 'admin_lives_widgets.dart';

class AdminGiftsScreen extends ConsumerStatefulWidget {
  const AdminGiftsScreen({super.key});

  @override
  ConsumerState<AdminGiftsScreen> createState() => _GiftsState();
}

class _GiftsState
    extends AdminLivesListState<AdminGiftsScreen, GiftsCatalogDto> {
  @override
  Future<GiftsCatalogDto> load() => ref.read(adminLivesDataProvider).gifts();

  Future<void> _edit([GiftTypeDto? gift]) async {
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => _GiftEditor(gift: gift)),
    );
    if (!mounted || result == null) return;
    reload();
    adminLivesNotice(context, result);
  }

  Future<void> _delete(GiftTypeDto gift) async {
    final confirmed = await confirmAdminLiveAction(
      context,
      title: '¿Eliminar regalo?',
      message: '«${gift.name}» se quitará del catálogo de regalos.',
      action: 'Eliminar',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    await mutate(() async {
      await ref.read(adminLivesDataProvider).deleteGift(gift.id);
      return 'Regalo eliminado.';
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: adminLivesBar(context, 'Regalos'),
    body: SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.margin),
            child: PrimaryButton(
              text: 'Crear regalo',
              onPressed: busy ? null : () => _edit(),
            ),
          ),
          Expanded(
            child: results(
              (catalog) => catalog.data.isEmpty
                  ? adminEmpty('Todavía no hay regalos', 'Actualizar', reload)
                  : adminRows([
                      for (final gift in catalog.data)
                        ListTile(
                          leading: _GiftImage(url: gift.imageUrl),
                          title: Text(gift.name),
                          subtitle: Text(
                            '${gift.coins} monedas · ${formatAdminNumber(gift.platformPercentage ?? 0)} % plataforma\n'
                            '${gift.isActive == false ? 'Inactivo' : 'Activo'}',
                          ),
                          isThreeLine: true,
                          onTap: busy ? null : () => _edit(gift),
                          trailing: PopupMenuButton<String>(
                            enabled: !busy,
                            tooltip: 'Acciones del regalo',
                            onSelected: (action) =>
                                action == 'edit' ? _edit(gift) : _delete(gift),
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
          ),
        ],
      ),
    ),
  );
}

class _GiftImage extends StatelessWidget {
  const _GiftImage({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    if (url == LivesFixtures.adminGiftImage || url.isEmpty) {
      return const Text('🎁');
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: AppNetworkImage(
        url: url,
        width: AppSpacing.xxl,
        height: AppSpacing.xxl,
      ),
    );
  }
}

class _GiftEditor extends ConsumerStatefulWidget {
  const _GiftEditor({this.gift});

  final GiftTypeDto? gift;

  @override
  ConsumerState<_GiftEditor> createState() => _GiftEditorState();
}

class _GiftEditorState extends AdminEditorState<_GiftEditor> {
  late final _name = field(widget.gift?.name);
  late final _coins = field(widget.gift?.coins);
  late final _image = field(widget.gift?.imageUrl);
  late final _animation = field(widget.gift?.animationUrl);
  late final _percentage = field(
    formatAdminNumber(widget.gift?.platformPercentage ?? 50),
  );
  late final _order = field(widget.gift?.sortOrder ?? 0);
  late bool _active = widget.gift?.isActive ?? true;
  bool _uploading = false;

  Future<void> _upload() async {
    setState(() => _uploading = true);
    try {
      final String url;
      if (AppEnv.useMock) {
        url = LivesFixtures.adminGiftImage;
      } else {
        final storage = ref.read(storageRepositoryProvider);
        final photo = await pickPhoto();
        if (!mounted || photo == null) return;
        if (await photo.length() > 5 * 1024 * 1024) {
          throw ValidationException('La imagen debe pesar hasta 5 MB.');
        }
        if (!mounted) return;
        url = await storage.upload(photo, UploadContext.products);
      }
      if (mounted) _image.text = url;
    } catch (error) {
      if (mounted) adminLivesNotice(context, adminLiveErrorText(error));
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _save() => submit(() async {
    final animation = _animation.text.trim();
    final body = UpsertGiftTypeDto(
      name: _name.text.trim(),
      imageUrl: _image.text.trim(),
      animationUrl: animation.isEmpty ? null : animation,
      coins: int.parse(_coins.text.trim(), radix: 10),
      platformPercentage: adminDecimal(_percentage.text.trim())!,
      isActive: _active,
      sortOrder: int.parse(_order.text.trim(), radix: 10),
    );
    await ref.read(adminLivesDataProvider).saveGift(widget.gift?.id, body);
    return widget.gift == null ? 'Regalo creado.' : 'Regalo actualizado.';
  });

  @override
  Widget build(BuildContext context) => editor(
    widget.gift == null ? 'Crear regalo' : 'Editar regalo',
    [
      AdminField('Nombre', _name, validator: (v) => adminText(v, 40)),
      AdminField(
        'Monedas',
        _coins,
        validator: (v) => adminInt(v, 1, 1000000),
        keyboardType: TextInputType.number,
      ),
      AdminField(
        'Imagen (URL)',
        _image,
        validator: (v) => adminText(v, 500),
        keyboardType: TextInputType.url,
        onChanged: (_) => setState(() {}),
      ),
      if (_image.text.trim().isNotEmpty)
        Align(
          alignment: Alignment.centerLeft,
          child: _GiftImage(url: _image.text.trim()),
        ),
      Align(
        alignment: Alignment.centerLeft,
        child: OutlinedButton.icon(
          onPressed: _uploading || saving ? null : _upload,
          icon: const Icon(Icons.image_outlined),
          label: Text(_uploading ? 'Subiendo imagen…' : 'Elegir imagen'),
        ),
      ),
      const SizedBox(height: AppSpacing.md),
      AdminField(
        'Animación (URL opcional)',
        _animation,
        validator: (v) => adminText(v, 500, optional: true),
        keyboardType: TextInputType.url,
      ),
      AdminField(
        'Porcentaje de la plataforma',
        _percentage,
        validator: (v) => validateAdminDecimal(v, 0, 2, max: 100),
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
      ),
      AdminField(
        'Orden',
        _order,
        validator: (v) => adminInt(v, 0),
        keyboardType: TextInputType.number,
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Activo'),
        value: _active,
        onChanged: saving ? null : (value) => setState(() => _active = value),
      ),
    ],
    _save,
    disabled: _uploading,
  );
}
