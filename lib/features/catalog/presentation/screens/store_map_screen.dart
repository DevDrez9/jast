import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/constants/enum_codec.dart';
import '../../../../core/location/location_service.dart';
import '../../../../core/models/zone_models.dart';
import '../../../../core/network/dto/store_discovery.dart';
import '../../../../core/providers/store_discovery_provider.dart';
import '../../../../core/providers/store_provider.dart' show normalizeStoreName;
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/error_state.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/v4/jota_map.dart';
import '../widgets/store_discovery_card.dart';

class StoreMapScreen extends ConsumerStatefulWidget {
  const StoreMapScreen({super.key});

  @override
  ConsumerState<StoreMapScreen> createState() => _StoreMapScreenState();
}

class _StoreMapScreenState extends ConsumerState<StoreMapScreen> {
  static const _bolivia = GeoPoint(-16.7, -64.8);

  final _controller = MapController();
  Timer? _debounce;
  StoreMapBounds? _bounds;
  Size? _mapSize;
  bool _ready = false;
  bool _locating = false;
  String? _selectedId;

  void _scheduleBounds() {
    if (!_ready || !mounted) return;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      final visible = _controller.camera.visibleBounds;
      final bounds = (
        north: visible.north.clamp(-90.0, 90.0).toDouble(),
        south: visible.south.clamp(-90.0, 90.0).toDouble(),
        east: visible.east.clamp(-180.0, 180.0).toDouble(),
        west: visible.west.clamp(-180.0, 180.0).toDouble(),
      );
      if (bounds != _bounds) setState(() => _bounds = bounds);
    });
  }

  void _mapReady() {
    _ready = true;
    _scheduleBounds();
  }

  Future<void> _locate() async {
    setState(() => _locating = true);
    final point = await LocationService.current();
    if (!mounted) return;
    setState(() => _locating = false);
    if (point == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'No pudimos obtener tu ubicación. Revisa el permiso de ubicación.',
          ),
        ),
      );
      return;
    }
    _moveTo(point);
  }

  void _moveTo(GeoPoint point) {
    if (!_ready) return;
    setState(() => _selectedId = null);
    _controller.move(LatLng(point.lat, point.lng), 13);
  }

  Future<void> _showCities(List<StoreMapCityDto> cities) async {
    final city = await showModalBottomSheet<StoreMapCityDto>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      sheetAnimationStyle: AppMotion.reduced(context)
          ? AnimationStyle.noAnimation
          : AppMotion.sheetStyle,
      builder: (_) => _CitiesSheet(cities: cities),
    );
    if (!mounted || city == null) return;
    final name = normalizeStoreName(city.city);
    final knownName = name == 'santa cruz de la sierra' ? 'santa cruz' : name;
    final center = CityCenters.all.entries
        .where((entry) => normalizeStoreName(entry.key) == knownName)
        .firstOrNull
        ?.value;
    if (center != null) {
      _moveTo(center);
      return;
    }
    context.push(
      Uri(
        path: '/stores',
        queryParameters: {
          'city': city.city,
          if (city.department != null) 'department': city.department!.api,
        },
      ).toString(),
    );
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bounds = _bounds;
    final result = bounds == null ? null : ref.watch(storeMapProvider(bounds));
    final data = result?.asData?.value;
    final pins = data?.pins ?? const <StoreMapPinDto>[];
    final cities = data?.cities ?? const <StoreMapCityDto>[];
    final selected = pins.where((pin) => pin.id == _selectedId).firstOrNull;
    final error = result?.asError?.error;

    return Scaffold(
      appBar: AppBar(title: const Text('Mapa de tiendas')),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (_mapSize != constraints.biggest) {
              _mapSize = constraints.biggest;
              WidgetsBinding.instance.addPostFrameCallback(
                (_) => _scheduleBounds(),
              );
            }
            return Stack(
              children: [
                Positioned.fill(
                  child: JotaMap(
                    center: _bolivia,
                    zoom: 5.3,
                    controller: _controller,
                    onMapReady: _mapReady,
                    onCameraChanged: (_) => _scheduleBounds(),
                    onTap: (_) {
                      if (_selectedId != null)
                        setState(() => _selectedId = null);
                    },
                    children: [
                      if (pins.isNotEmpty)
                        MarkerLayer(
                          markers: [
                            for (final pin in pins)
                              Marker(
                                point: LatLng(pin.point!.lat, pin.point!.lng),
                                width: 48,
                                height: 48,
                                child: Semantics(
                                  selected: _selectedId == pin.id,
                                  child: IconButton(
                                    tooltip: pin.storeName,
                                    onPressed: () =>
                                        setState(() => _selectedId = pin.id),
                                    style: IconButton.styleFrom(
                                      backgroundColor: _selectedId == pin.id
                                          ? AppColors.primary
                                          : AppColors.surface,
                                      side: const BorderSide(
                                        color: AppColors.border,
                                      ),
                                    ),
                                    icon: StoreDiscoveryLogo(
                                      url: pin.logoUrl,
                                      size: 32,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
                Positioned(
                  top: AppSpacing.md,
                  right: AppSpacing.margin,
                  child: FilledButton.tonalIcon(
                    onPressed: !_ready || _locating ? null : _locate,
                    icon: const Icon(Icons.my_location),
                    label: Text(
                      _locating ? 'Buscando ubicación…' : 'Mi ubicación',
                    ),
                  ),
                ),
                if (result == null || result.isLoading)
                  Positioned(
                    top: AppSpacing.xl,
                    left: AppSpacing.margin,
                    child: Semantics(
                      label: 'Cargando tiendas',
                      child: const SkeletonPulse(
                        child: SkeletonBox(width: 64, height: AppSpacing.md),
                      ),
                    ),
                  ),
                if (error != null && bounds != null)
                  Center(
                    child: Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.margin,
                      ),
                      child: ErrorState.fromError(
                        error,
                        onRetry: () => ref.invalidate(storeMapProvider(bounds)),
                      ),
                    ),
                  ),
                if (data != null && pins.isEmpty)
                  Positioned(
                    top: AppSpacing.xxl * 2,
                    left: AppSpacing.margin,
                    right: AppSpacing.margin,
                    child: Align(
                      alignment: Alignment.topLeft,
                      child: Material(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.sm,
                          ),
                          child: Text(
                            'Ninguna tienda marcó su punto en esta zona. Búscalas por ciudad.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                      ),
                    ),
                  ),
                if (selected != null ||
                    cities.isNotEmpty ||
                    (data != null && pins.isEmpty))
                  Positioned(
                    left: AppSpacing.margin,
                    right: AppSpacing.margin,
                    bottom: AppSpacing.xxl,
                    child: selected == null
                        ? Align(
                            alignment: Alignment.bottomRight,
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                backgroundColor: AppColors.surface,
                              ),
                              onPressed: cities.isEmpty
                                  ? () => context.push('/stores')
                                  : () => _showCities(cities),
                              icon: Icon(
                                cities.isEmpty
                                    ? Icons.storefront_outlined
                                    : Icons.list,
                              ),
                              label: Text(
                                cities.isEmpty ? 'Ver tiendas' : 'Ciudades',
                              ),
                            ),
                          )
                        : _PinCard(
                            pin: selected,
                            onClose: () => setState(() => _selectedId = null),
                          ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _PinCard extends StatelessWidget {
  const _PinCard({required this.pin, required this.onClose});

  final StoreMapPinDto pin;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final address = pin.publicAddress;
    final city = pin.city;

    return Material(
      color: AppColors.surface,
      elevation: 2,
      shadowColor: AppColors.shadow,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                StoreDiscoveryLogo(url: pin.logoUrl, size: 40),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        pin.storeName,
                        style: text.titleMedium,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (city != null && city.isNotEmpty)
                        Text(
                          city,
                          style: text.bodySmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Cerrar detalle de tienda',
                  onPressed: onClose,
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            if (address != null && address.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                child: Text(
                  address,
                  style: text.bodyMedium,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            const SizedBox(height: AppSpacing.xs),
            PrimaryButton(
              text: 'Ver tienda',
              onPressed: () =>
                  context.push('/store-profile/${Uri.encodeComponent(pin.id)}'),
            ),
          ],
        ),
      ),
    );
  }
}

class _CitiesSheet extends StatelessWidget {
  const _CitiesSheet({required this.cities});

  final List<StoreMapCityDto> cities;

  @override
  Widget build(BuildContext context) {
    final ordered = [...cities]
      ..sort((a, b) {
        final count = b.count.compareTo(a.count);
        return count == 0 ? a.city.compareTo(b.city) : count;
      });
    final number = NumberFormat.decimalPattern('es_BO');

    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.margin,
              0,
              AppSpacing.margin,
              AppSpacing.sm,
            ),
            child: Text(
              'Ciudades',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: ordered.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final city = ordered[index];
                final count = city.count == 1
                    ? '1 tienda'
                    : '${number.format(city.count)} tiendas';
                return ListTile(
                  title: Text('${city.city} · $count'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).pop(city),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
