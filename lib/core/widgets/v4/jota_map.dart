import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../location/location_service.dart';
import '../../models/zone_models.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../v4/v4_providers.dart';
import '../primary_button.dart';

/// Un punto en el mapa (tienda, depósito, entrega, repartidor…).
class MapMark {
  const MapMark(this.point, {this.color = AppColors.primaryDark, this.icon = Icons.location_on, this.label, this.size = 36});
  final GeoPoint point;
  final Color color;
  final IconData icon;
  final String? label;
  final double size;
}

/// Una línea (geometría de la ruta, tramo hacia la próxima parada).
class MapLine {
  const MapLine(this.points, {this.color = AppColors.primary, this.width = 4, this.dashed = false});
  final List<GeoPoint> points;
  final Color color;
  final double width;
  final bool dashed;
}

LatLng _ll(GeoPoint p) => LatLng(p.lat, p.lng);

/// Mapa base de JOTA. Con `mapboxPublicToken` (`GET /config/maps`) usa los
/// mosaicos de Mapbox; si no, OpenStreetMap. Sin red muestra el fondo
/// liso con los puntos y líneas igual.
class JotaMap extends ConsumerWidget {
  const JotaMap({
    super.key,
    required this.center,
    this.zoom = 14,
    this.marks = const [],
    this.lines = const [],
    this.controller,
    this.onCenterChanged,
    this.onCameraChanged,
    this.onMapReady,
    this.onTap,
    this.interactive = true,
    this.fitToMarks = false,
    this.children = const [],
  });

  final GeoPoint center;
  final double zoom;
  final List<MapMark> marks;
  final List<MapLine> lines;
  final MapController? controller;
  final ValueChanged<GeoPoint>? onCenterChanged;
  final ValueChanged<MapCamera>? onCameraChanged;
  final VoidCallback? onMapReady;
  final ValueChanged<GeoPoint>? onTap;
  final bool interactive;

  /// Encuadra todos los puntos al abrir.
  final bool fitToMarks;
  final List<Widget> children;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(mapsConfigProvider).value;
    final token = config?.mapboxPublicToken;
    final style = (config?.styleUrl ?? 'mapbox://styles/mapbox/streets-v12').replaceFirst('mapbox://styles/', '');
    final points = [for (final m in marks) _ll(m.point), for (final l in lines) ...l.points.map(_ll)];
    final canFit = fitToMarks && points.length >= 2;
    return FlutterMap(
      mapController: controller,
      options: MapOptions(
        initialCenter: _ll(center),
        initialZoom: zoom,
        initialCameraFit: canFit ? CameraFit.coordinates(coordinates: points, padding: const EdgeInsets.all(48), maxZoom: 16) : null,
        backgroundColor: AppColors.surfaceContainerLow,
        interactionOptions: InteractionOptions(flags: interactive ? InteractiveFlag.all & ~InteractiveFlag.rotate : InteractiveFlag.none),
        onMapReady: onMapReady,
        onTap: onTap == null
            ? null
            : (_, point) => onTap!(GeoPoint(point.latitude, point.longitude)),
        onPositionChanged: onCameraChanged == null && onCenterChanged == null
            ? null
            : (camera, _) {
                onCameraChanged?.call(camera);
                onCenterChanged?.call(GeoPoint(camera.center.latitude, camera.center.longitude));
              },
      ),
      children: [
        if (token != null && token.isNotEmpty)
          TileLayer(
            urlTemplate: 'https://api.mapbox.com/styles/v1/{id}/tiles/256/{z}/{x}/{y}@2x?access_token={accessToken}',
            additionalOptions: {'id': style, 'accessToken': token},
            userAgentPackageName: 'bo.jota.store',
          )
        else
          TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', userAgentPackageName: 'bo.jota.store'),
        if (lines.isNotEmpty)
          PolylineLayer(
            polylines: [
              for (final l in lines)
                if (l.points.length >= 2)
                  Polyline(
                    points: [for (final p in l.points) _ll(p)],
                    color: l.color,
                    strokeWidth: l.width,
                    pattern: l.dashed ? StrokePattern.dashed(segments: const [10, 8]) : const StrokePattern.solid(),
                  ),
            ],
          ),
        if (marks.isNotEmpty)
          MarkerLayer(
            markers: [
              for (final m in marks)
                Marker(
                  point: _ll(m.point),
                  width: m.label == null ? m.size : 140,
                  height: m.label == null ? m.size : m.size + 22,
                  alignment: Alignment.topCenter,
                  child: _MarkView(mark: m),
                ),
            ],
          ),
        ...children,
        RichAttributionWidget(
          alignment: AttributionAlignment.bottomLeft,
          attributions: [TextSourceAttribution(token != null && token.isNotEmpty ? '© Mapbox © OpenStreetMap' : '© OpenStreetMap')],
        ),
      ],
    );
  }
}

class _MarkView extends StatelessWidget {
  const _MarkView({required this.mark});
  final MapMark mark;

  @override
  Widget build(BuildContext context) {
    final icon = Icon(mark.icon, color: mark.color, size: mark.size, shadows: const [Shadow(blurRadius: 4, color: Colors.black26)]);
    if (mark.label == null) return icon;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(6), boxShadow: const [BoxShadow(blurRadius: 3, color: Colors.black26)]),
          child: Text(mark.label!, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
        ),
        icon,
      ],
    );
  }
}

/// Abre el mapa a pantalla completa para marcar un punto (pin fijo al
/// centro, se mueve el mapa). Devuelve el punto o null si se cancela.
Future<GeoPoint?> pickPointOnMap(
  BuildContext context, {
  required GeoPoint initial,
  String title = 'Marca el punto de entrega',
  String? hint,
  bool selectOnTap = false,
  GeoPoint? selectedPoint,
}) {
  return Navigator.of(context).push<GeoPoint>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => _PinPickerPage(
        initial: initial,
        title: title,
        hint: hint,
        selectOnTap: selectOnTap,
        selectedPoint: selectedPoint,
      ),
    ),
  );
}

class _PinPickerPage extends StatefulWidget {
  const _PinPickerPage({
    required this.initial,
    required this.title,
    required this.selectOnTap,
    this.selectedPoint,
    this.hint,
  });
  final GeoPoint initial;
  final String title;
  final String? hint;
  final bool selectOnTap;
  final GeoPoint? selectedPoint;

  @override
  State<_PinPickerPage> createState() => _PinPickerPageState();
}

class _PinPickerPageState extends State<_PinPickerPage> {
  final _controller = MapController();
  late GeoPoint _center = widget.initial;
  late GeoPoint? _selected = widget.selectedPoint;
  bool _locating = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _myLocation() async {
    setState(() => _locating = true);
    final here = await LocationService.current();
    if (!mounted) return;
    setState(() => _locating = false);
    if (here == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No pudimos leer tu ubicación. Revisa el permiso de ubicación.')));
      return;
    }
    _controller.move(LatLng(here.lat, here.lng), 17);
    setState(() {
      _center = here;
      _selected = here;
    });
  }

  @override
  Widget build(BuildContext context) {
    final point = widget.selectOnTap ? _selected : _center;
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Stack(
        children: [
          Positioned.fill(
            child: JotaMap(
              center: widget.initial,
              zoom: widget.selectOnTap && widget.selectedPoint == null ? 13 : 16,
              controller: _controller,
              onCenterChanged: widget.selectOnTap
                  ? null
                  : (p) => setState(() => _center = p),
              onTap: widget.selectOnTap
                  ? (p) => setState(() => _selected = p)
                  : null,
              marks: widget.selectOnTap && point != null
                  ? [MapMark(point)]
                  : const [],
            ),
          ),
          if (!widget.selectOnTap) const IgnorePointer(
            child: Center(
              child: Padding(
                padding: EdgeInsets.only(bottom: 40),
                child: Icon(Icons.location_on, size: 48, color: AppColors.errorDark, shadows: [Shadow(blurRadius: 6, color: Colors.black38)]),
              ),
            ),
          ),
          Positioned(
            top: AppSpacing.md,
            left: AppSpacing.md,
            right: AppSpacing.md,
            child: Material(
              elevation: 2,
              borderRadius: BorderRadius.circular(AppRadius.md),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Text(widget.hint ?? 'Mueve el mapa hasta que el pin quede en la puerta. El repartidor llega a este punto.'),
              ),
            ),
          ),
          Positioned(
            right: AppSpacing.md,
            bottom: 110,
            child: widget.selectOnTap
                ? FilledButton.tonalIcon(
                    onPressed: _locating ? null : _myLocation,
                    icon: const Icon(Icons.my_location),
                    label: Text(_locating ? 'Buscando ubicación…' : 'Usar mi ubicación'),
                  )
                : FloatingActionButton.small(
                    heroTag: 'pin_my_location',
                    onPressed: _locating ? null : _myLocation,
                    child: _locating ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.my_location),
                  ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.all(AppSpacing.margin),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (point != null)
              Text(point.label, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textTertiary)),
            const SizedBox(height: AppSpacing.sm),
            PrimaryButton(
              text: 'Usar este punto',
              icon: Icons.check,
              onPressed: point == null || _locating ? null : () => Navigator.of(context).pop(point),
            ),
          ],
        ),
      ),
    );
  }
}

/// Vista previa chica de un punto con botón para cambiarlo.
class MapPinField extends StatelessWidget {
  const MapPinField({super.key, required this.value, required this.fallbackCenter, required this.onChanged, this.label = 'Ubicación en el mapa', this.errorText, this.pickerTitle, this.pickerHint, this.selectOnTap = false});

  final GeoPoint? value;
  final GeoPoint fallbackCenter;
  final ValueChanged<GeoPoint> onChanged;
  final String label;
  final String? errorText;
  final String? pickerTitle;
  final String? pickerHint;
  final bool selectOnTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    Future<void> pick() async {
      final p = await pickPointOnMap(
        context,
        initial: value ?? fallbackCenter,
        title: pickerTitle ?? 'Marca el punto de entrega',
        hint: pickerHint,
        selectOnTap: selectOnTap,
        selectedPoint: value,
      );
      if (p != null && context.mounted) onChanged(p);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: text.labelLarge),
        const SizedBox(height: AppSpacing.xs),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: SizedBox(
            height: 140,
            child: value == null
                ? InkWell(
                    onTap: pick,
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerLow,
                        border: Border.all(color: errorText != null ? AppColors.errorDark : AppColors.border),
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                      child: const Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [Icon(Icons.add_location_alt_outlined, size: 32), SizedBox(height: 4), Text('Marcar en el mapa')],
                        ),
                      ),
                    ),
                  )
                : Stack(
                    children: [
                      Positioned.fill(
                        child: JotaMap(
                          key: ValueKey(value),
                          center: value!,
                          zoom: 16,
                          interactive: false,
                          marks: [MapMark(value!, color: AppColors.errorDark)],
                        ),
                      ),
                      Positioned(
                        right: 8,
                        bottom: 8,
                        child: FilledButton.tonalIcon(onPressed: pick, icon: const Icon(Icons.edit_location_alt_outlined, size: 18), label: const Text('Cambiar')),
                      ),
                    ],
                  ),
          ),
        ),
        if (errorText != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(errorText!, style: text.bodySmall?.copyWith(color: AppColors.errorDark)),
          ),
      ],
    );
  }
}
