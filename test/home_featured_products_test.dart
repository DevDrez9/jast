import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/core/config/app_env.dart';
import 'package:jota_store/core/network/dto/dto.dart';
import 'package:jota_store/core/network/mappers/catalog_dto_mappers.dart';
import 'package:jota_store/core/providers/catalog_provider.dart';
import 'package:jota_store/core/providers/featured_provider.dart';
import 'package:jota_store/features/catalog/presentation/widgets/home_featured_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';

HomeFeaturedItemDto _item(
  String id, {
  required String sellerId,
  bool sponsored = false,
  int viewCount = 1,
}) => HomeFeaturedItemDto(
  id: id,
  sellerId: sellerId,
  title: id,
  sponsored: sponsored,
  viewCount: viewCount,
  price: 10,
  stockAvailable: 5,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    final wasMock = AppEnv.useMock;
    SharedPreferences.setMockInitialValues({'app_demo_mode': false});
    AppEnv.load(await SharedPreferences.getInstance());
    addTearDown(() async {
      SharedPreferences.setMockInitialValues({'app_demo_mode': wasMock});
      AppEnv.load(await SharedPreferences.getInstance());
    });
  });

  test('API: la portada muestra solo los productos de destacados', () async {
    final first = _item('Primer popular', sellerId: 'active', viewCount: 2);
    final second = _item('Segundo popular', sellerId: 'active', viewCount: 20);
    final sponsored = _item(
      'Producto patrocinado',
      sellerId: 'active',
      sponsored: true,
    );
    final cached = _item('Producto en caché', sellerId: 'paused', viewCount: 100);
    var featured = [first, sponsored, second];

    final container = ProviderContainer(
      overrides: [
        homeFeaturedProductsProvider.overrideWith(
          (ref) async => featured,
        ),
      ],
    );
    addTearDown(container.dispose);
    container.read(productsProvider.notifier).upsertAll([cached.toProduct()]);
    expect(container.read(productsProvider).single.id, cached.id);
    await container.read(homeFeaturedProductsProvider.future);

    final cards = container.read(homeFeaturedApiItemsProvider);
    expect(cards.map((card) => (card.product.id, card.sponsored)), [
      (sponsored.id, true),
      (first.id, false),
      (second.id, false),
    ]);

    featured = [];
    container.invalidate(homeFeaturedProductsProvider);
    await container.read(homeFeaturedProductsProvider.future);

    expect(container.read(homeFeaturedApiItemsProvider), isEmpty);
    expect(container.read(productsProvider).single.id, cached.id);
  });

  test('removeSeller elimina todos los productos de esa tienda', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final products = container.read(productsProvider.notifier);
    final first = _item('first', sellerId: 'active').toProduct();
    final second = _item('second', sellerId: 'other').toProduct();
    products.upsertAll([
      _item('paused-1', sellerId: 'paused').toProduct(),
      first,
      _item('paused-2', sellerId: 'paused').toProduct(),
      second,
    ]);

    products.removeSeller('paused');

    expect(container.read(productsProvider), [first, second]);
  });

  testWidgets('El selector muestra tres chips y desplaza el texto grande', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(2)),
              child: CatalogSortBar(),
            ),
          ),
        ),
      ),
    );

    ChoiceChip chip(String label) => tester.widget(
      find.widgetWithText(ChoiceChip, label),
    );
    expect(find.byType(ChoiceChip), findsNWidgets(3));
    expect(chip('Para ti').selected, isTrue);
    expect(chip('Recientes').selected, isFalse);
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'Más vistos'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Más vistos'));
    await tester.pumpAndSettle();
    expect(chip('Más vistos').selected, isTrue);
    expect(chip('Para ti').selected, isFalse);
  });
}
