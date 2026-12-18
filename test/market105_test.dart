import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/core/network/api/chat_api.dart';
import 'package:jota_store/core/network/api_client.dart';
import 'package:jota_store/core/network/dto/dto.dart';
import 'package:jota_store/core/theme/app_theme.dart';
import 'package:jota_store/core/widgets/image_viewer.dart';
import 'package:jota_store/features/catalog/data/catalog_mappers.dart';
import 'package:jota_store/features/catalog/data/catalog_repository.dart';
import 'package:jota_store/features/catalog/presentation/widgets/store_filters.dart';

void main() {
  testWidgets('Visor con una imagen muestra el cierre y el contador en blanco', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: const ImageViewer(urls: ['']),
    ));
    expect(tester.widget<CloseButton>(find.byType(CloseButton)).color, Colors.white);
    expect(tester.widget<Text>(find.text('1 / 1')).style?.color, Colors.white);
    expect(tester.widget<AppBar>(find.byType(AppBar)).shape, const Border());
  });

  test('Rubros en orden, con compatibilidad para la categoría anterior', () {
    const a = {'id': 'a', 'name': 'Calzado'};
    const b = {'id': 'b', 'name': 'Ropa'};
    final seller = sellerFromPublicStore({'storeCategory': a, 'categories': [b, a]});
    expect(seller.categories.map((c) => c.name), ['Ropa', 'Calzado']);
    expect(sellerFromPublicStore({'storeCategory': a}).categories.single.id, 'a');
    expect(sellerFromPublicStore({}).categories, isEmpty);
    const patch = UpdateStoreProfileDto(categoryIds: ['b', 'a'], storeCategoryId: 'b');
    expect(patch.toJson()['categoryIds'], ['b', 'a']);
    expect(patch.toJson()['storeCategoryId'], 'b');
  });

  test('Archivo por usuario, sin cuerpo y con bandejas separadas', () async {
    final requests = <RequestOptions>[];
    final dio = Dio();
    dio.interceptors.add(InterceptorsWrapper(onRequest: (r, h) {
      requests.add(r);
      h.resolve(Response<dynamic>(requestOptions: r, data: r.method == 'GET'
          ? [] : {'archived': r.path.endsWith('/archive')}));
    }));
    final api = ChatApi(ApiClient(dio));
    for (final value in [true, false]) {
      expect(await api.setArchived('abc', value), isTrue);
      expect(requests.last.method, 'POST');
      expect(requests.last.data, isNull);
      expect(requests.last.path, '/chat/sessions/abc/${value ? 'archive' : 'unarchive'}');
      await api.getMySessions(archived: value);
      expect(requests.last.queryParameters['archived'].toString(), value.toString());
    }
    expect(ChatSessionListItemDto.fromJson({}).archived, isFalse);
    expect(ChatSessionEntity.fromJson({'archived': true}).archived, isTrue);
  });

  test('Catálogo local combina nombre, categoría y subcategoría', () {
    final p = productFromJson({'title': 'Bolso azul', 'categoryId': 'a', 'subcategoryId': 'b'});
    expect(matchesStoreProduct(p, ' BOLSO ', 'a', 'b'), isTrue);
    expect(matchesStoreProduct(p, 'rojo', null, null), isFalse);
    expect(matchesStoreProduct(p, '', 'otra', null), isFalse);
    expect(matchesStoreProduct(p, '', null, 'otra'), isFalse);
  });

  test('Búsqueda paginada envía filtros de tienda y público', () async {
    final dio = Dio();
    late RequestOptions request;
    dio.interceptors.add(InterceptorsWrapper(onRequest: (r, h) {
      request = r;
      h.resolve(Response(requestOptions: r, data: {'data': [], 'total': 0}));
    }));
    await CatalogRepository(ApiClient(dio)).search(
      sellerId: 's', q: 'azul', categoryId: 'a', subcategoryId: 'b', audience: 'KIDS', page: 2,
    );
    for (final e in {'sellerId': 's', 'q': 'azul', 'categoryId': 'a', 'subcategoryId': 'b',
      'audience': 'KIDS', 'page': '2'}.entries) {
      expect(request.queryParameters[e.key].toString(), e.value);
    }
  });

  testWidgets('Visor abre en la imagen seleccionada, permite zoom y se cierra', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (context) => Scaffold(
      body: TextButton(
        onPressed: () => Navigator.push(context, MaterialPageRoute<void>(
          builder: (_) => const ImageViewer(urls: ['', ''], index: 1),
        )),
        child: const Text('Abrir'),
      ),
    ))));
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    expect(find.text('2 / 2'), findsOneWidget);
    expect(tester.widget<InteractiveViewer>(find.byType(InteractiveViewer).first).maxScale, greaterThan(1));
    await tester.drag(find.byType(PageView), const Offset(650, 0));
    await tester.pumpAndSettle();
    expect(find.text('1 / 2'), findsOneWidget);
    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();
    expect(find.byType(ImageViewer), findsNothing);
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(PageView), const Offset(0, 160));
    await tester.pumpAndSettle();
    expect(find.byType(ImageViewer), findsNothing);
  });

  test('Público opcional se conserva al editar y se puede quitar', () {
    final p = productFromJson({'audience': 'WOMEN'});
    expect(productToJson(p.copyWith(title: 'Nuevo'))['audience'], 'WOMEN');
    final empty = productFromJson({});
    expect(productToJson(empty), isNot(contains('audience')));
    expect(productToJson(empty, clearAudience: true), containsPair('audience', null));
  });
}
