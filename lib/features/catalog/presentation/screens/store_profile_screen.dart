import 'businesses_screen.dart';
import '../../../../core/network/dto/dto.dart' show IdNameDto;
import '../../../../core/providers/catalog_provider.dart' show categoriesProvider;
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:image_picker/image_picker.dart';
import '../../../../core/config/app_features.dart';
import '../widgets/store_banner.dart';
import 'store_banner_crop_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/auth/auth_provider.dart';
import '../../../../core/config/app_env.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/network/api_call.dart';
import '../../../../core/network/dto/store_discovery.dart';
import '../../../../core/network/storage_repository.dart';
import '../../../../core/providers/logistics_provider.dart';
import '../../../../core/providers/seller_onboarding_provider.dart';
import '../../../../core/providers/store_provider.dart';
import '../../../../core/providers/store_discovery_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/v4/v4_providers.dart';
import '../../../../core/widgets/v4/jota_map.dart';
import '../../../../core/widgets/v4/zone_widgets.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/city_picker.dart';
import '../../../../core/widgets/primary_button.dart';
import '../models/catalog_mock_data.dart';
import 'store_followers_screen.dart';
import '../../../../core/utils/formatters.dart';

/// "Mi tienda" (`PATCH /stores/profile`): datos, **dirección de recojo**
/// (donde pasa el repartidor; sin ella el checkout falla) y **respuesta
/// automática** del chat. Primer paso del onboarding: la tienda nace como
/// `Tienda-xxxxxxxx` en "Por definir". El nombre es único (409).
class StoreProfileScreen extends ConsumerStatefulWidget {
  const StoreProfileScreen({super.key});

  @override
  ConsumerState<StoreProfileScreen> createState() => _StoreProfileScreenState();
}

class _StoreProfileScreenState extends ConsumerState<StoreProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _pickupReference;
  late final TextEditingController _pickupPhone;
  late final TextEditingController _pickupHours;
  late final TextEditingController _autoReply;
  late final TextEditingController _description;
  late final TextEditingController _publicAddress;
  late String _city;
  late BolivianDepartment _storeDepartment;
  late String _storeCity;
  DeliveryZone? _zone;
  GeoPoint? _pin;
  GeoPoint? _publicPoint;
  late bool _showOnMap;
  late bool _showWhatsapp;
  bool _savingWhatsapp = false;
  bool _tried = false;
  late bool _autoReplyEnabled;
  bool _saving = false;
  final _rubros = <String, String>{};

  /// Logo: `POST /storage/upload` (context=profiles) → `logoUrl`.
  String? _logoUrl;
  bool _uploadingLogo = false;
  bool _uploadingBanner = false;

  Future<void> _pickBanner() async {
    if (_uploadingBanner) return;
    setState(() => _uploadingBanner = true);
    try {
      final source = await showDialog<ImageSource>(
        context: context,
        builder: (dialogContext) => SimpleDialog(
          title: const Text('Cambiar portada'),
          children: [
            SimpleDialogOption(
              onPressed: () => Navigator.pop(dialogContext, ImageSource.gallery),
              child: const Text('Galería'),
            ),
            SimpleDialogOption(
              onPressed: () => Navigator.pop(dialogContext, ImageSource.camera),
              child: const Text('Cámara'),
            ),
          ],
        ),
      );
      if (source == null || !mounted) return;
      final file = await pickPhoto(source: source);
      if (file == null || !mounted) return;
      const limit = 5 * 1024 * 1024;
      if (await file.length() > limit) {
        _bannerNotice('La portada debe pesar como máximo 5 MB.');
        return;
      }
      final bytes = await file.readAsBytes();
      final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
      final double ratio;
      try {
        final descriptor = await ui.ImageDescriptor.encoded(buffer);
        try {
          ratio = descriptor.width / descriptor.height;
        } finally {
          descriptor.dispose();
        }
      } finally {
        buffer.dispose();
      }
      if (!mounted) return;
      final crop = await Navigator.of(context).push<Uint8List>(
        MaterialPageRoute(builder: (_) => StoreBannerCropScreen(bytes: bytes, imageRatio: ratio)),
      );
      if (crop == null || !mounted) return;
      if (crop.lengthInBytes > limit) {
        _bannerNotice('La portada recortada supera los 5 MB.');
        return;
      }
      final url = AppEnv.useMock
          ? 'data:image/png;base64,${base64Encode(crop)}'
          : await ref.read(storageRepositoryProvider).upload(
              XFile.fromData(crop, name: 'portada.png', mimeType: 'image/png'),
              UploadContext.profiles,
            );
      if (!mounted) return;
      if (url.isEmpty) {
        _bannerNotice('No se recibió la dirección de la portada.');
        return;
      }
      await ref.read(storeProfileProvider.notifier).updateBanner(url);
      _bannerNotice('Portada actualizada');
    } catch (error) {
      _bannerNotice(apiErrorText(error));
    } finally {
      if (mounted) setState(() => _uploadingBanner = false);
    }
  }

  void _bannerNotice(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _pickLogo() async {
    if (_uploadingLogo) return;
    try {
      final file = await pickPhoto();
      if (file == null || !mounted) return;
      if (AppEnv.useMock) {
        setState(() => _logoUrl = 'https://picsum.photos/seed/logo-${DateTime.now().millisecondsSinceEpoch}/200/200');
        return;
      }
      setState(() => _uploadingLogo = true);
      final url = await ref.read(storageRepositoryProvider).upload(file, UploadContext.profiles);
      if (mounted) setState(() => _logoUrl = url);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(apiErrorText(e))));
    } finally {
      if (mounted) setState(() => _uploadingLogo = false);
    }
  }

  @override
  void initState() {
    super.initState();
    final profile = ref.read(storeProfileProvider);
    for (final c in profile.categories.take(5)) {
      _rubros[c.id] = c.name;
    }
    if (_rubros.isEmpty && profile.storeCategoryId != null) {
      _rubros[profile.storeCategoryId!] = 'Rubro actual';
    }
    final pickup = ref.read(storePickupProvider(CatalogMockData.currentSellerId));
    _name = TextEditingController(text: profile.storeName.startsWith('Tienda-') ? '' : profile.storeName);
    final profileCity = profile.city.trim();
    _storeDepartment = profile.department;
    _storeCity = profileCity == 'Por definir' ? '' : profileCity;
    _city = pickup?.city ?? _storeCity;
    _zone = pickup?.pickupZone;
    _pin = pickup?.pin;
    _pickupReference = TextEditingController(text: pickup?.reference ?? '');
    _pickupPhone = TextEditingController(text: pickup?.phone ?? '+591 ');
    _pickupHours = TextEditingController(text: pickup?.hours ?? '');
    _autoReplyEnabled = profile.autoReplyEnabled;
    _autoReply = TextEditingController(text: profile.autoReplyTemplate ?? kDefaultAutoReply);
    _description = TextEditingController(text: profile.description ?? '');
    _publicAddress = TextEditingController(text: profile.mapSettings.publicAddress ?? '');
    _publicPoint = profile.mapSettings.point;
    _showOnMap = profile.mapSettings.showOnMap;
    _showWhatsapp = profile.showWhatsapp;
    _logoUrl = profile.logoUrl;
  }

  @override
  void dispose() {
    _name.dispose();
    _pickupReference.dispose();
    _pickupPhone.dispose();
    _pickupHours.dispose();
    _autoReply.dispose();
    _description.dispose();
    _publicAddress.dispose();
    super.dispose();
  }

  String? _optional(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();

  Future<void> _setWhatsappVisibility(bool value) async {
    final previous = _showWhatsapp;
    setState(() {
      _showWhatsapp = value;
      _savingWhatsapp = true;
    });
    final error = await ref.read(storeProfileProvider.notifier).setWhatsappVisibility(value);
    if (!mounted) return;
    setState(() {
      _savingWhatsapp = false;
      if (error != null) _showWhatsapp = previous;
    });
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
    }
  }

  Future<void> _save() async {
    if (_saving || _savingWhatsapp) return;
    final deliveryEnabled = ref.read(AppFeatures.deliveryEnabled);
    final initialProfile = ref.read(storeProfileProvider);
    final wasProvisional = initialProfile.isProvisional;
    setState(() => _tried = true);
    if (_rubros.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Elige al menos un rubro')));
      return;
    }
    final locationValid = deliveryEnabled ? _zone != null && _pin != null : _storeCity.isNotEmpty;
    if (!(_formKey.currentState?.validate() ?? false) || !locationValid ||
        (_showOnMap && _publicPoint == null)) {
      HapticFeedback.mediumImpact();
      return;
    }
    final publicAddress = _optional(_publicAddress);
    final mapChanged = _showOnMap != initialProfile.mapSettings.showOnMap ||
        _publicPoint != initialProfile.mapSettings.point ||
        publicAddress != initialProfile.mapSettings.publicAddress;
    setState(() => _saving = true);
    final error = await ref.read(storeProfileProvider.notifier).save(
          storeName: _name.text.trim(),
          categories: [
            for (final c in _rubros.entries)
              IdNameDto(id: c.key, name: ref.read(categoriesProvider).where((x) => x.id == c.key).firstOrNull?.name ?? c.value),
          ],
          department: deliveryEnabled ? _zone!.department : _storeDepartment,
          city: deliveryEnabled ? _zone!.city : _storeCity,
          pickup: !deliveryEnabled ? null : StorePickup(
            department: _zone!.department,
            city: _zone!.city,
            pickupZone: _zone,
            lat: _pin!.lat,
            lng: _pin!.lng,
            reference: _optional(_pickupReference),
            // Solo el prefijo «+591 » cuenta como vacío.
            phone: normalizeBoPhone(_pickupPhone.text).length <= 4 ? null : normalizeBoPhone(_pickupPhone.text),
            hours: _optional(_pickupHours),
          ),
          autoReplyEnabled: _autoReplyEnabled,
          autoReplyTemplate: _autoReply.text.trim(),
          description: _description.text.trim(),
          logoUrl: _logoUrl,
          mapSettings: mapChanged
              ? StoreMapSettingsDto(
                  showOnMap: _showOnMap,
                  point: _publicPoint,
                  publicAddress: publicAddress,
                )
              : null,
        );
    if (!mounted) return;
    if (error != null) {
      setState(() => _saving = false);
      // 409: el nombre de tienda ya existe.
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    if (mapChanged) ref.invalidate(storeMapProvider);
    await ref.read(authProvider.notifier).refreshMe();
    if (!mounted) return;
    setState(() => _saving = false);
    final readiness = ref.read(sellerReadinessProvider);
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Tienda actualizada')));
    // Siguiente paso del onboarding.
    if (readiness.needsIdentity && readiness.kycStatus != KycStatus.pending && readiness.kycStatus != KycStatus.manualReview) {
      context.go(!deliveryEnabled && wasProvisional ? '/store' : '/store/verify-identity');
    } else if (context.canPop()) {
      context.pop();
    } else {
      context.go('/store');
    }
  }

  Widget _section(String title, String? subtitle) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xl, bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: textTheme.headlineSmall),
          if (subtitle != null) Text(subtitle, style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final profile = ref.watch(storeProfileProvider);
    final deliveryEnabled = ref.watch(AppFeatures.deliveryEnabled);
    final provisional = profile.isProvisional;
    final options = {for (final c in ref.watch(categoriesProvider)) c.id: c.name};
    for (final c in _rubros.entries) {
      options.putIfAbsent(c.key, () => c.value);
    }
    final hasPickup = ref.watch(storePickupProvider(CatalogMockData.currentSellerId))?.hasLocation ?? false;

    return Scaffold(
      appBar: AppBar(title: const Text('Mi tienda')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.margin),
          children: [
            ListTile(contentPadding:EdgeInsets.zero,leading:const Icon(Icons.storefront_outlined),
 title:const Text('Mis negocios'),trailing:const Icon(Icons.chevron_right),
 onTap:()=>Navigator.of(context).push(MaterialPageRoute<void>(builder:(_)=>const BusinessesScreen()))),
            const StoreFollowersTile(contentPadding: EdgeInsets.zero),
            if (deliveryEnabled && (provisional || !hasPickup))
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(AppRadius.md)),
                child: Text(
                  provisional && !ref.watch(AppFeatures.sellerIdentityRequired)
                      ? 'Ponle nombre a tu tienda y dinos dónde recoge el repartidor.'
                      : provisional
                      ? (AppFeatures.paymentsEnabled
                          ? 'Paso 1 de 3: ponle nombre a tu tienda y dinos dónde recoge el repartidor. Después verificas tu carnet y agregas tu cuenta bancaria.'
                          : 'Paso 1 de 2: ponle nombre a tu tienda y dinos dónde recoge el repartidor. Después verificas tu carnet.')
                      : 'Falta tu ubicación de recojo (zona y punto en el mapa): sin ella los compradores no pueden pagar tus productos.',
                  style: textTheme.bodyMedium?.copyWith(color: AppColors.primaryDark),
                ),
              ),
            const SizedBox(height: AppSpacing.lg),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.lg),
              child: StoreBanner(url: profile.bannerUrl),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: _uploadingBanner || _saving ? null : _pickBanner,
                icon: _uploadingBanner
                    ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.photo_camera_outlined),
                label: const Text('Cambiar portada'),
              ),
            ),
            Row(
              children: [
                ClipOval(child: AppNetworkImage(url: _logoUrl, width: 64, height: 64, iconSize: 24)),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text('Logo de la tienda', style: textTheme.labelLarge),
                ),
                _uploadingLogo
                    ? const SizedBox.square(dimension: 24, child: CircularProgressIndicator(strokeWidth: 2))
                    : TextButton.icon(
                        onPressed: _pickLogo,
                        icon: const Icon(Icons.photo_outlined),
                        label: Text(_logoUrl == null || _logoUrl!.isEmpty ? 'Subir logo' : 'Cambiar'),
                      ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Nombre de la tienda'),
              validator: (v) => (v == null || v.trim().length < 3) ? 'Mínimo 3 caracteres' : null,
            ),
            const SizedBox(height: AppSpacing.md),
            Text('Rubros · ${_rubros.length}/5', style: textTheme.titleMedium),
            const Text('El primero que elijas será el principal.'),
            Wrap(spacing: AppSpacing.sm, children: [
              for (final c in options.entries)
                FilterChip(
                  label: Text(c.key == _rubros.keys.firstOrNull ? '${c.value} · Principal' : c.value),
                  selected: _rubros.containsKey(c.key),
                  onSelected: _saving || (_rubros.length == 5 && !_rubros.containsKey(c.key))
                      ? null
                      : (selected) => setState(() {
                          if (selected) {
                            _rubros[c.key] = c.value;
                          } else {
                            _rubros.remove(c.key);
                          }
                        }),
                ),
            ]),
            const SizedBox(height: AppSpacing.md),
            TextFormField(
              controller: _description,
              maxLines: 3,
              maxLength: 500,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Sobre la tienda (opcional)',
                hintText: 'Qué vendes, garantía, horarios de atención',
              ),
            ),
            if (deliveryEnabled) ...[
              _section('Ubicación de recojo', 'Un repartidor de Jast recoge aquí tus pedidos. Con la zona se arman las rutas de recojo y se calcula el envío.'),
              ZonePicker(
                label: 'Zona de recojo',
                value: _zone,
                errorText: _tried && _zone == null ? 'Elige la zona de tu tienda' : null,
                onChanged: (z) => setState(() {
                  if (_zone != null && _zone!.city != z.city) _pin = null;
                  _zone = z;
                  _city = z.city;
                }),
              ),
              const SizedBox(height: AppSpacing.lg),
              MapPinField(
                label: 'Punto de recojo',
                value: _pin,
                fallbackCenter: _zone == null ? CityCenters.of(_city) : zoneCenterOf(ref, _zone!),
                errorText: _tried && _pin == null ? 'Marca en el mapa dónde recoge el repartidor' : null,
                onChanged: (p) => setState(() => _pin = p),
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _pickupReference,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Referencia (opcional)', hintText: 'Ej. galería, local 12'),
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _pickupPhone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Celular para el repartidor'),
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _pickupHours,
                decoration: const InputDecoration(labelText: 'Horario de recojo (opcional)', hintText: 'Ej. Lun a sáb, 9:00 a 19:00'),
              ),
            ] else ...[
              _section('Ubicación de la tienda', null),
              CityPicker(
                department: _storeDepartment,
                city: _storeCity,
                showZoneHint: false,
                requiredCityMessage: 'Elige la ciudad de tu tienda',
                autovalidateMode: _tried ? AutovalidateMode.always : AutovalidateMode.disabled,
                onChanged: (department, city) => setState(() {
                  _storeDepartment = department;
                  _storeCity = city;
                }),
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Mostrar mi tienda en el mapa'),
              value: _showOnMap,
              onChanged: _saving ? null : (value) => setState(() => _showOnMap = value),
              subtitle: const Text(
                'Solo se muestra este punto público, nunca tu dirección de recogida.',
              ),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Mostrar mi WhatsApp'),
              subtitle: const Text('Los compradores podrán escribirte a tu número de Jast'),
              value: _showWhatsapp,
              onChanged: _saving || _savingWhatsapp ? null : _setWhatsappVisibility,
            ),
            if (_showOnMap) ...[
              const SizedBox(height: AppSpacing.md),
              Text('Dirección pública (opcional)', style: textTheme.labelLarge),
              const SizedBox(height: AppSpacing.xs),
              TextFormField(
                controller: _publicAddress,
                enabled: !_saving,
                maxLength: 120,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  hintText: 'Ej. Av. América, galería central',
                ),
                validator: (value) => (value?.trim().runes.length ?? 0) > 120
                    ? 'Usa hasta 120 caracteres'
                    : null,
              ),
              const SizedBox(height: AppSpacing.sm),
              MapPinField(
                label: 'Punto público',
                value: _publicPoint,
                fallbackCenter: CityCenters.of(deliveryEnabled ? _city : _storeCity),
                pickerTitle: 'Marca el punto público',
                pickerHint: 'Toca el mapa para marcar el punto que verán tus clientes.',
                selectOnTap: true,
                errorText: _tried && _publicPoint == null ? 'Marca el punto público de tu tienda' : null,
                onChanged: (point) {
                  if (!_saving) setState(() => _publicPoint = point);
                },
              ),
            ],
            _section(
              'Respuesta automática',
              deliveryEnabled
                  ? 'Cuando un comprador abre una conversación nueva, le llega un mensaje con precio, oferta, stock, tallas y costo de envío estimado.'
                  : 'Cuando un comprador abre una conversación nueva, le llega un mensaje con precio, oferta, stock y tallas.',
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _autoReplyEnabled,
              onChanged: (v) => setState(() => _autoReplyEnabled = v),
              title: Text('Activar respuesta automática', style: textTheme.labelLarge),
            ),
            if (_autoReplyEnabled)
              TextFormField(
                controller: _autoReply,
                maxLines: 3,
                maxLength: 500,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Saludo'),
              ),
            const SizedBox(height: AppSpacing.xl),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.margin),
          child: PrimaryButton(text: 'Guardar', isLoading: _saving, onPressed: _uploadingBanner || _savingWhatsapp ? null : _save),
        ),
      ),
    );
  }
}
