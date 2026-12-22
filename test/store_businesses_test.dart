import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:jota_store/core/error/app_exception.dart';
import 'package:jota_store/core/network/storage_repository.dart';
import 'package:jota_store/core/theme/app_colors.dart';
import 'package:jota_store/core/widgets/product_card.dart';
import 'package:jota_store/features/catalog/presentation/models/catalog_models.dart';
import 'package:jota_store/features/catalog/presentation/screens/public_store_profile_screen.dart';

XFile _photo(int i, {int bytes = 10}) =>
    XFile.fromData(Uint8List(bytes), name: 'foto$i.jpg', path: 'foto$i.jpg');

void main() {
  Future<void> openStore(WidgetTester tester, Size size, {double text = 1}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = text;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(const ProviderScope(
      child: MaterialApp(home: PublicStoreProfileScreen(sellerId: 'seller_1')),
    ));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  testWidgets('la tienda filtra sus productos por negocio', (tester) async {
    await openStore(tester, const Size(400, 2400));
    expect(find.text('Nuestros negocios'), findsOneWidget);
    expect(find.text('3 productos'), findsOneWidget);
    expect(find.byType(ProductCard), findsNWidgets(3));

    await tester.tap(find.text('TechZone Celulares').first);
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
    expect(find.byType(ProductCard), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('la tienda cabe a 320 px con el texto al 200 %', (tester) async {
    await openStore(tester, const Size(320, 3000), text: 2);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  test('un color o icono desconocido no rompe el negocio', () {
    final b = StoreBusiness.fromJson({'id': 'x', 'name': 'Nuevo', 'color': 'neon'});
    expect(b.icon, 'store');
    expect(AppColors.business(b.color), AppColors.business('berry'));
  });

  test('sube diez fotos en tandas de cinco', () async {
    final batches = <int>[], urls = <String>[];
    final issues = await uploadProductPhotos(
      [for (var i = 0; i < 12; i++) _photo(i)],
      remaining: 10,
      send: (files) async {
        batches.add(files.length);
        return [for (final f in files) f.name];
      },
      progress: (added, _, _) => urls.addAll(added),
    );
    expect(batches, [5, 5]);
    expect(urls, hasLength(10));
    expect(issues.single, contains('10'));
  });

  test('si falla una foto conserva las demás; con 429 se detiene', () async {
    final urls = <String>[];
    var issues = await uploadProductPhotos(
      [for (var i = 0; i < 3; i++) _photo(i)],
      remaining: 10,
      send: (files) async => files.length > 1 || files.first.name == 'foto1.jpg'
          ? throw Exception('red')
          : [files.first.name],
      progress: (added, _, _) => urls.addAll(added),
    );
    expect(urls, ['foto0.jpg', 'foto2.jpg']);
    expect(issues, hasLength(1));

    var calls = 0;
    issues = await uploadProductPhotos(
      [for (var i = 0; i < 10; i++) _photo(i)],
      remaining: 10,
      send: (_) async {
        calls++;
        throw ServerException('espera', statusCode: 429);
      },
      progress: (_, _, _) {},
    );
    expect(calls, 1);
    expect(issues.single, contains('minuto'));
  });
}
