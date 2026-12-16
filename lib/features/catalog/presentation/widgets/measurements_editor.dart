import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/network/mappers/catalog_dto_mappers.dart' show measurementsToJson;
import '../models/catalog_mock_data.dart';
import '../models/catalog_models.dart';

/// Medidas por talla (ropa y calzado): solo los campos que permite la
/// subcategoría (`GET /categories/subcategories/:id/measurement-fields`),
/// en cm, mayores a 0 y hasta 300, máximo 20 tallas.
class MeasurementsEditor extends StatefulWidget {
  const MeasurementsEditor({
    super.key,
    required this.fields,
    required this.initial,
    required this.onChanged,
    this.isRequired = false,
    this.variantSizes = const [],
  });

  final bool isRequired;
  final List<String> variantSizes;

  static const commonFields = [
    'largo', 'ancho', 'ancho_pecho', 'busto', 'hombros', 'largo_manga',
    'ancho_manga', 'contorno_cuello', 'cintura', 'cadera', 'tiro',
    'entrepierna', 'ancho_pierna', 'ancho_basta', 'largo_pie',
  ];

  final List<MeasurementField> fields;
  final ProductMeasurements? initial;
  final ValueChanged<ProductMeasurements?> onChanged;

  @override
  State<MeasurementsEditor> createState() => _MeasurementsEditorState();
}

class _MeasurementsEditorState extends State<MeasurementsEditor> {
  late final Map<String, Map<String, double>> _sizes = {
    for (final e in (widget.initial?.sizes ?? const <String, Map<String, double>>{}).entries) e.key: Map.of(e.value),
  };
  late final _initialSizes = widget.initial?.sizes ?? const <String, Map<String, double>>{};
  late final _notes = TextEditingController(text: widget.initial?.notes ?? '');
  late String _unit = widget.initial?.unit ?? 'cm';
  final _newSize = TextEditingController();

  @override
  void dispose() {
    _notes.dispose();
    _newSize.dispose();
    super.dispose();
  }

  static final _sizeName = RegExp(r'^[A-Za-z0-9./\- ]{1,10}$');

  ProductMeasurements? get _value {
    final sizes = {
      for (final entry in _sizes.entries)
        if (widget.isRequired || entry.value.isNotEmpty) entry.key: Map.of(entry.value),
    };
    return sizes.isEmpty
        ? null
        : ProductMeasurements(unit: _unit, sizes: sizes, notes: _notes.text.trim());
  }

  void _emit() => widget.onChanged(_value);

  String? _validateMeasurements() {
    final measurements = _value;
    if (measurements == null) {
      return widget.isRequired ? 'Agrega al menos una talla e indica sus medidas' : null;
    }
    if (_unit != 'cm') return 'Quita las tallas y vuelve a ingresar sus medidas en cm';
    final sizes = measurements.sizes;
    if (sizes.length > ProductMeasurements.maxSizes) return 'Máximo 20 tallas';
    final allowed = {...MeasurementsEditor.commonFields, ...widget.fields.map((f) => f.key)};
    for (final entry in sizes.entries) {
      if (!_sizeName.hasMatch(entry.key)) return 'Talla inválida: ${entry.key}';
      if (entry.value.keys.any((key) => !allowed.contains(key))) {
        return 'Quita la talla ${entry.key} y vuelve a ingresarla con las medidas de esta subcategoría';
      }
    }
    if (widget.isRequired) {
      for (final size in widget.variantSizes) {
        if (!sizes.containsKey(size)) return 'Faltan las medidas de la talla $size';
      }
    }
    if (sizes.values.every((row) => row.values.every((value) => value.isFinite)) &&
        utf8.encode(jsonEncode(measurementsToJson(measurements))).length > 8 * 1024) {
      return 'Las medidas por talla superan el máximo de 8 KB';
    }
    return null;
  }

  String? _validateSizeName(String? value) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) return null;
    if (!_sizeName.hasMatch(name)) return 'Usa 1 a 10 letras, números o signos . / -';
    if (_sizes.containsKey(name) || _sizes.containsKey(name.toUpperCase())) {
      return 'Esta talla ya existe';
    }
    if (_sizes.length >= ProductMeasurements.maxSizes) return 'Máximo 20 tallas';
    return 'Pulsa Agregar talla para guardar esta talla';
  }

  final _newSizeKey = GlobalKey<FormFieldState<String>>();

  void _addSize() {
    final raw = _newSize.text.trim();
    final name = widget.variantSizes.contains(raw) ? raw : raw.toUpperCase();
    if (name.isEmpty) return;
    if (!_sizeName.hasMatch(raw) ||
        _sizes.containsKey(name) ||
        _sizes.length >= ProductMeasurements.maxSizes) {
      _newSizeKey.currentState?.validate();
      return;
    }
    HapticFeedback.selectionClick();
    setState(() {
      if (_sizes.isEmpty) _unit = 'cm';
      _sizes[name] = {};
      _newSize.clear();
    });
    _newSizeKey.currentState?.validate();
    _emit();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final requiredKeys = widget.fields.map((field) => field.key).toSet();
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FormField<Object>(
            validator: (_) => _validateMeasurements(),
            builder: (field) => InputDecorator(
              decoration: InputDecoration(
                border: InputBorder.none,
                contentPadding: EdgeInsets.zero,
                errorText: field.errorText,
                errorMaxLines: 3,
              ),
              child: Text(
                widget.isRequired ? 'Medidas por talla (obligatorio)' : 'Medidas por talla (opcional)',
                style: textTheme.headlineSmall,
              ),
            ),
          ),
          if (widget.isRequired) const Text('Agrega al menos una talla e indica sus medidas en cm.'),
          Text(
            'Ayudan a elegir la talla y salen en la respuesta automática del chat. Campos: ${widget.fields.map((f) => f.label).join(', ')}.',
            style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
          ),
          const SizedBox(height: AppSpacing.md),
          // Una tarjeta por talla con las medidas en una grilla de 2 o 3
          // columnas: antes iban 4–6 casillas en una sola fila (unos 40 dp
          // cada una) y no se veían ni los números ni los nombres.
          for (final size in _sizes.keys.toList()) ...[
            Row(
              children: [
                Text('Talla $size', style: textTheme.labelLarge),
                const Spacer(),
                IconButton(
                  tooltip: 'Quitar talla $size',
                  visualDensity: VisualDensity.compact,
                  onPressed: () {
                    setState(() => _sizes.remove(size));
                    _emit();
                  },
                  icon: const Icon(Icons.close, size: 18),
                ),
              ],
            ),
            LayoutBuilder(
              builder: (context, constraints) {
                const gap = AppSpacing.sm;
                final perRow = constraints.maxWidth >= 300 ? 3 : 2;
                final width = (constraints.maxWidth - gap * (perRow - 1)) / perRow;
                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: [
                    for (final f in [
                      ...widget.fields,
                      for (final key in MeasurementsEditor.commonFields)
                        if (!requiredKeys.contains(key) && (_initialSizes[size]?.containsKey(key) ?? false))
                          MeasurementField(key: key, label: CatalogMockData.measurementLabel(key)),
                    ])
                      SizedBox(
                        width: width,
                        child: TextFormField(
                          key: ValueKey('$size/${f.key}'),
                          initialValue: _sizes[size]![f.key]?.toString().replaceAll(RegExp(r'\.0$'), '') ?? '',
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: InputDecoration(
                            labelText: f.label,
                            floatingLabelBehavior: FloatingLabelBehavior.always,
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                            errorMaxLines: 2,
                          ),
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) {
                              return widget.isRequired && requiredKeys.contains(f.key) ? 'Requerido' : null;
                            }
                            final n = double.tryParse(v.replaceAll(',', '.'));
                            if (n == null || !n.isFinite || n <= 0 || n > ProductMeasurements.maxValue) {
                              return 'Mayor a 0, hasta 300 cm';
                            }
                            return null;
                          },
                          onChanged: (v) {
                            final n = double.tryParse(v.replaceAll(',', '.'));
                            if (n == null || !n.isFinite || n <= 0 || n > ProductMeasurements.maxValue) {
                              _sizes[size]!.remove(f.key);
                            } else {
                              _sizes[size]![f.key] = n;
                            }
                            _emit();
                          },
                        ),
                      ),
                  ],
                );
              },
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  key: _newSizeKey,
                  controller: _newSize,
                  validator: _validateSizeName,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    hintText: 'Talla (S, M, 40…)',
                    isDense: true,
                    errorMaxLines: 3,
                  ),
                  onFieldSubmitted: (_) => _addSize(),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              TextButton.icon(onPressed: _addSize, icon: const Icon(Icons.add), label: const Text('Agregar talla')),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          TextFormField(
            controller: _notes,
            validator: (value) =>
                (value?.trim().length ?? 0) > 300 ? 'Máximo 300 caracteres' : null,
            decoration: const InputDecoration(hintText: 'Notas (opcional): cómo se midió, horma…', isDense: true),
            onChanged: (_) => _emit(),
          ),
        ],
      ),
    );
  }
}

/// Tabla de medidas para el detalle del producto.
class MeasurementsTable extends StatelessWidget {
  const MeasurementsTable({super.key, required this.measurements, required this.labelFor});
  final ProductMeasurements measurements;
  final String Function(String key) labelFor;

  String _fmt(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1).replaceAll('.', ',');

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final fields = measurements.fields;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            headingRowHeight: 36,
            dataRowMinHeight: 32,
            dataRowMaxHeight: 40,
            horizontalMargin: AppSpacing.sm,
            columnSpacing: AppSpacing.md,
            columns: [
              const DataColumn(label: Text('Talla')),
              for (final f in fields)
                DataColumn(
                  label: Text(
                    labelFor(f) == 'Ancho de pecho' ? 'Pecho' : labelFor(f),
                    softWrap: false,
                  ),
                  numeric: true,
                  tooltip: labelFor(f),
                ),
            ],
            rows: [
              for (final size in sortSizes(measurements.sizes.keys))
                DataRow(cells: [
                  DataCell(Text(size, style: textTheme.labelLarge)),
                  for (final f in fields)
                    DataCell(Text(measurements.sizes[size]![f] == null ? '—' : _fmt(measurements.sizes[size]![f]!))),
                ]),
            ],
          ),
        ),
        Text(
          'Medidas en ${measurements.unit}.${measurements.notes == null ? '' : ' ${measurements.notes}'}',
          style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
        ),
      ],
    );
  }
}
