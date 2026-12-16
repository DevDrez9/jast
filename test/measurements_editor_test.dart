import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/features/catalog/presentation/models/catalog_models.dart';
import 'package:jota_store/features/catalog/presentation/widgets/measurements_editor.dart';

void main() {
  for (final mandatory in [false, true]) {
    testWidgets('Medidas por talla con isRequired=$mandatory', (tester) async {
      final form = GlobalKey<FormState>();
      ProductMeasurements? value;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Form(
              key: form,
              child: MeasurementsEditor(
                fields: const [
                  MeasurementField(key: 'largo', label: 'Largo'),
                  MeasurementField(key: 'ancho', label: 'Ancho'),
                ],
                variantSizes: const ['M', 'L', 'XL'],
                initial: const ProductMeasurements(sizes: {'M': {}, 'L': {}}),
                isRequired: mandatory,
                onChanged: (m) => value = m,
              ),
            ),
          ),
        ),
      ));

      expect(form.currentState!.validate(), !mandatory);
      final length = find.byKey(const ValueKey('M/largo'));
      await tester.enterText(length, '45,5');
      expect(form.currentState!.validate(), !mandatory);
      if (mandatory) {
        await tester.pump();
        expect(find.text('Faltan las medidas de la talla XL'), findsOneWidget);
        expect(find.text('Requerido'), findsWidgets);
      } else {
        expect(find.text('Medidas por talla (opcional)'), findsOneWidget);
        expect(value?.sizes, {
          'M': {'largo': 45.5},
        });
        await tester.enterText(length, '301');
        expect(form.currentState!.validate(), isFalse);
        await tester.enterText(length, '');
        expect(form.currentState!.validate(), isTrue);
        expect(value, isNull);
      }
    });
  }
}
