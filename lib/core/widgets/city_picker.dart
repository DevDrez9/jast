import 'package:flutter/material.dart';
import '../constants/app_enums.dart';
import '../constants/delivery_zones.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../utils/status_labels.dart';

/// Departamento + ciudad. Ofrece la lista de ciudades del departamento (el
/// backend normaliza el nombre igual) y deja escribir otra.
class CityPicker extends StatefulWidget {
  const CityPicker({
    super.key,
    required this.department,
    required this.city,
    required this.onChanged,
    this.showZoneHint = true,
    this.requiredCityMessage,
    this.autovalidateMode = AutovalidateMode.disabled,
  });

  final BolivianDepartment department;
  final String city;
  final void Function(BolivianDepartment department, String city) onChanged;

  /// Muestra «Zona de reparto: La Paz · El Alto · …».
  final bool showZoneHint;
  final String? requiredCityMessage;
  final AutovalidateMode autovalidateMode;

  @override
  State<CityPicker> createState() => _CityPickerState();
}

class _CityPickerState extends State<CityPicker> {
  static const _other = '__otra__';
  late final TextEditingController _otherController;
  late bool _usingOther;

  List<String> get _cities => DeliveryZones.citiesByDepartment[widget.department] ?? const [];

  @override
  void initState() {
    super.initState();
    _usingOther = widget.city.isNotEmpty && !_cities.contains(DeliveryZones.normalizeCity(widget.city));
    _otherController = TextEditingController(text: _usingOther ? widget.city : '');
  }

  @override
  void dispose() {
    _otherController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final normalized = DeliveryZones.normalizeCity(widget.city);
    final selected = _usingOther ? _other : (_cities.contains(normalized) ? normalized : null);
    final zone = widget.city.trim().isEmpty ? null : DeliveryZones.zoneOf(widget.city);
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButtonFormField<BolivianDepartment>(
          initialValue: widget.department,
          decoration: const InputDecoration(labelText: 'Departamento'),
          items: [
            for (final d in BolivianDepartment.values) DropdownMenuItem(value: d, child: Text(d.label)),
          ],
          onChanged: (d) {
            if (d == null || d == widget.department) return;
            final first = (DeliveryZones.citiesByDepartment[d] ?? const <String>[]).firstOrNull ?? '';
            setState(() {
              _usingOther = false;
              _otherController.clear();
            });
            widget.onChanged(d, first);
          },
        ),
        const SizedBox(height: AppSpacing.md),
        DropdownButtonFormField<String>(
          key: ValueKey('city-${widget.department.name}-$_usingOther'),
          initialValue: selected,
          autovalidateMode: widget.autovalidateMode,
          decoration: const InputDecoration(labelText: 'Ciudad'),
          items: [
            for (final c in _cities) DropdownMenuItem(value: c, child: Text(c)),
            const DropdownMenuItem(value: _other, child: Text('Otra ciudad…')),
          ],
          validator: (v) => (v == null && widget.city.trim().isEmpty)
              ? widget.requiredCityMessage ?? 'Elige la ciudad'
              : null,
          onChanged: (c) {
            if (c == null) return;
            if (c == _other) {
              setState(() => _usingOther = true);
              widget.onChanged(widget.department, _otherController.text.trim());
              return;
            }
            setState(() => _usingOther = false);
            widget.onChanged(widget.department, c);
          },
        ),
        if (_usingOther) ...[
          const SizedBox(height: AppSpacing.md),
          TextFormField(
            controller: _otherController,
            autovalidateMode: widget.autovalidateMode,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Nombre de la ciudad', hintText: 'Ej. Montero'),
            validator: (v) => (v == null || v.trim().isEmpty)
                ? widget.requiredCityMessage ?? 'Escribe la ciudad'
                : null,
            onChanged: (v) => widget.onChanged(widget.department, v.trim()),
          ),
        ],
        if (widget.showZoneHint && zone != null && zone.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            DeliveryZones.metropolitan.containsKey(zone)
                ? 'Zona de reparto: ${DeliveryZones.describeZone(zone)}'
                : 'Zona de reparto: $zone',
            style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
          ),
        ],
      ],
    );
  }
}
