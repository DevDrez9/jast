import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/core/config/app_env.dart';
import 'package:jota_store/core/providers/catalog_provider.dart';
import 'package:jota_store/core/storage/storage_provider.dart';
import 'package:jota_store/features/catalog/presentation/models/catalog_models.dart';
import 'package:jota_store/features/catalog/presentation/screens/category_management_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Categories extends CategoriesNotifier {
  _Categories(super.ref) {
    state = [
      Category(
        id: 'ropa',
        name: 'Ropa',
        imageUrl: '',
        subcategories: [
          for (var i = 0; i < 17; i++) Subcategory(id: 's$i', name: 'Sub $i', categoryId: 'ropa'),
        ],
      ),
    ];
  }

  Category? sent;

  @override
  Future<String?> save(Category category) async {
    sent = category;
    return null;
  }
}

void main() {
  testWidgets('Tocar el ícono abre la edición y guarda el ícono nuevo', (tester) async {
    final wasMock = AppEnv.useMock;
    SharedPreferences.setMockInitialValues({'app_demo_mode': true});
    final prefs = await SharedPreferences.getInstance();
    AppEnv.load(prefs);
    addTearDown(() => AppEnv.save(prefs, demo: wasMock));
    late _Categories notifier;
    await tester.pumpWidget(ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        categoriesProvider.overrideWith((ref) => notifier = _Categories(ref)),
      ],
      child: const MaterialApp(home: CategoryManagementScreen()),
    ));

    await tester.tap(find.byTooltip('Cambiar ícono de Ropa'));
    await tester.pumpAndSettle();
    expect(find.text('Editar categoría'), findsOneWidget);
    expect(find.text('Sub 0'), findsNothing, reason: 'el ícono no despliega la fila');

    await tester.tap(find.text('Subir ícono'));
    await tester.pump();
    expect(find.text('Cambiar ícono'), findsOneWidget);
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(notifier.sent?.imageUrl, isNotEmpty);

    // Con muchas subcategorías, "Editar" queda a la vista al desplegar.
    await tester.tap(find.text('Ropa'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Editar').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
