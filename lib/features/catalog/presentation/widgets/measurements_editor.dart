import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../models/catalog_models.dart';

/// Medidas por talla (ropa y calzado): solo los campos que permite la
/// subcategoría (`GET /categories/subcategories/:id/measurement-fields`),
/// en cm, mayores a 0 y hasta 300, máximo 20 tallas.
class MeasurementsEditor extends StatefulWidget {
  const MeasurementsEditor({super.key, required this.fields, required this.initial, required this.onChanged});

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
  late final _notes = TextEditingController(text: widget.initial?.notes ?? '');
  final _newSize = TextEditingController();

  @override
  void dispose() {
    _notes.dispose();
    _newSize.dispose();
    super.dispose();
  }

  void _emit() {
    final clean = {
      for (final e in _sizes.entries)
        e.key: {for (final m in e.value.entries) if (m.value > 0) m.key: m.value},
    }..removeWhere((_, v) => v.isEmpty);
    widget.onChanged(clean.isEmpty ? null : ProductMeasurements(sizes: clean, notes: _notes.text.trim().isEmpty ? null : _notes.text.trim()));
  }

  void _addSize() {
    final name = _newSize.text.trim().toUpperCase();
    if (name.isEmpty || _sizes.containsKey(name)) return;
    if (_sizes.length >= ProductMeasurements.maxSizes) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Máximo 20 tallas')));
      return;
    }
    HapticFeedback.selectionClick();
    setState(() {
      _sizes[name] = {};
      _newSize.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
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
          Text('Medidas por talla (cm)', style: textTheme.headlineSmall),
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
                    for (final f in widget.fields)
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
                            if (v == null || v.trim().isEmpty) return null;
                            final n = double.tryParse(v.replaceAll(',', '.'));
                            if (n == null || n <= 0 || n > ProductMeasurements.maxValue) return 'Entre 1 y 300 cm';
                            return null;
                          },
                          onChanged: (v) {
                            final n = double.tryParse(v.replaceAll(',', '.'));
                            if (n == null) {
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
                child: TextField(
                  controller: _newSize,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(hintText: 'Talla (S, M, 40…)', isDense: true),
                  onSubmitted: (_) => _addSize(),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              TextButton.icon(onPressed: _addSize, icon: const Icon(Icons.add), label: const Text('Agregar talla')),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: _notes,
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
