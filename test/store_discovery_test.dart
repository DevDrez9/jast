import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/core/constants/app_enums.dart';
import 'package:jota_store/core/models/zone_models.dart';
import 'package:jota_store/core/network/api/store_discovery_api.dart';
import 'package:jota_store/core/network/api_client.dart';
import 'package:jota_store/core/network/dto/dto.dart';
import 'package:jota_store/core/network/dto/store_discovery.dart';
import 'package:jota_store/core/providers/store_discovery_provider.dart';
import 'package:jota_store/features/catalog/presentation/widgets/home_store_wall.dart';

StoreWallItemDto _store(String id, {String city = 'Cochabamba'}) =>
    StoreWallItemDto.fromJson({
      'id': id,
      'storeName': 'Mercado $id',
      'city': city,
      'department': 'COCHABAMBA',
    });

void main() {
  test('lee las tiendas del muro y conserva un cursor numérico', () {
    final page = StoreWallPageDto.fromJson({
      'items': [
        {
          'id': 'seller-1',
          'storeName': 'Tejidos Illimani',
          'logoUrl': 'https://ejemplo.com/logo.jpg',
          'bannerUrl': null,
          'city': 'El Alto',
          'department': 'LA_PAZ',
          'followersCount': 781,
          'isVerified': true,
          'isLive': true,
          'previewImages': ['a.jpg', 'b.jpg', 'c.jpg', 'd.jpg'],
          'score': 393,
        },
      ],
      'nextCursor': 20,
    });

    final store = page.items.single;
    expect(page.nextCursor, 20);
    expect(store.id, 'seller-1');
    expect(store.storeName, 'Tejidos Illimani');
    expect(store.logoUrl, endsWith('logo.jpg'));
    expect(store.bannerUrl, isNull);
    expect(store.city, 'El Alto');
    expect(store.department, BolivianDepartment.laPaz);
    expect(store.followersCount, 781);
    expect(store.isVerified, isTrue);
    expect(store.isLive, isTrue);
    expect(store.previewImages, ['a.jpg', 'b.jpg', 'c.jpg']);
    expect(store.score, 393);
    expect(
      StoreWallPageDto.fromJson({'items': [], 'nextCursor': null}).nextCursor,
      isNull,
    );
  });

  test(
    'el mapa lee coordenadas públicas y descarta pines sin punto público',
    () {
      final result = StoreMapDto.fromJson({
        'pins': [
          {
            'id': 'seller-1',
            'storeName': 'Librería Illimani',
            'city': 'La Paz',
            'publicLat': -16.51,
            'publicLng': -68.12,
            'publicAddress': 'Av. 6 de Agosto',
            'pickupLat': -16.48,
            'pickupLng': -68.15,
          },
          {'id': 'privada', 'pickupLat': -16.48, 'pickupLng': -68.15},
        ],
        'cities': [
          {'city': 'Cochabamba', 'department': 'COCHABAMBA', 'count': 120},
        ],
      });

      expect(result.pins.single.id, 'seller-1');
      expect(result.pins.single.point, const GeoPoint(-16.51, -68.12));
      expect(result.pins.single.publicAddress, 'Av. 6 de Agosto');
      expect(result.cities.single.city, 'Cochabamba');
      expect(result.cities.single.department, BolivianDepartment.cochabamba);
      expect(result.cities.single.count, 120);
    },
  );

  test('el perfil carga y guarda el punto público por separado del recojo', () {
    final json = {
      'publicLat': '-17.38',
      'publicLng': -66.15,
      'publicAddress': 'Paseo del Prado',
      'showOnMap': true,
      'pickupLat': '-17.45',
      'pickupLng': '-66.19',
    };

    final session = MeSellerProfileDto.fromJson(json);
    final profile = StoreProfileDto.fromJson(json);
    expect(session.mapSettings.point, const GeoPoint(-17.38, -66.15));
    expect(profile.mapSettings.showOnMap, isTrue);
    expect(profile.mapSettings.publicAddress, 'Paseo del Prado');
    expect(profile.pickupLat, -17.45);
    expect(MeSellerProfileDto.fromJson({}).mapSettings.showOnMap, isFalse);
    expect(const UpdateStoreProfileDto(bannerUrl: 'banner.jpg').toJson(), {
      'bannerUrl': 'banner.jpg',
    });
    expect(
      UpdateStoreProfileDto(
        mapSettings: StoreMapSettingsDto(point: session.mapSettings.point),
      ).toJson(),
      {
        'showOnMap': false,
        'publicLat': -17.38,
        'publicLng': -66.15,
        'publicAddress': null,
      },
    );
  });

  test('GET del mapa envía los cuatro límites visibles en la query', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://ejemplo.com'));
    addTearDown(dio.close);
    late RequestOptions request;
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          request = options;
          handler.resolve(
            Response<Object>(
              requestOptions: options,
              data: {'pins': [], 'cities': []},
            ),
          );
        },
      ),
    );
    const bounds = (north: -12.0, south: -22.0, east: -58.5, west: -69.8);

    await StoreDiscoveryApi(ApiClient(dio)).map(bounds);

    expect(request.method, 'GET');
    expect(request.path, '/stores/map');
    expect(request.uri.queryParameters, {
      'north': '-12.0',
      'south': '-22.0',
      'east': '-58.5',
      'west': '-69.8',
    });
  });

  test(
    'el muro usa nextCursor, evita cargas paralelas y termina en null',
    () async {
      final first = Completer<StoreWallPageDto>();
      final last = Completer<StoreWallPageDto>();
      final requested = <int>[];
      final container = ProviderContainer.test(
        overrides: [
          storeWallPageFetcherProvider.overrideWithValue(({
            required cursor,
            required limit,
          }) {
            expect(limit, 20);
            requested.add(cursor);
            return cursor == 0 ? first.future : last.future;
          }),
        ],
      );
      final provider = storeWallProvider(null);
      container.listen(provider, (_, _) {});
      final controller = container.read(provider.notifier);

      first.complete(StoreWallPageDto(items: [_store('a')], nextCursor: 37));
      await Future<void>.delayed(Duration.zero);
      expect(container.read(provider).items.map((store) => store.id), ['a']);
      final loading = controller.loadMore();
      await controller.loadMore();
      last.complete(StoreWallPageDto(items: [_store('a'), _store('b')]));
      await loading;
      await controller.loadMore();

      expect(requested, [0, 37]);
      expect(container.read(provider).items.map((store) => store.id), [
        'a',
        'b',
      ]);
      expect(container.read(provider).nextCursor, isNull);
    },
  );

  test('refrescar descarta respuestas de una paginación anterior', () async {
    final pending = Completer<StoreWallPageDto>();
    var initialReads = 0;
    final container = ProviderContainer.test(
      overrides: [
        storeWallPageFetcherProvider.overrideWithValue(({
          required cursor,
          required limit,
        }) async {
          if (cursor != 0) return pending.future;
          initialReads++;
          return initialReads == 1
              ? StoreWallPageDto(items: [_store('a')], nextCursor: 20)
              : StoreWallPageDto(items: [_store('b')]);
        }),
      ],
    );
    final provider = storeWallProvider(null);
    container.listen(provider, (_, _) {});
    final controller = container.read(provider.notifier);

    await Future<void>.delayed(Duration.zero);
    final previousPage = controller.loadMore();
    await controller.refresh();
    pending.complete(StoreWallPageDto(items: [_store('c')]));
    await previousPage;

    expect(container.read(provider).items.single.id, 'b');
    expect(container.read(provider).nextCursor, isNull);
    expect(initialReads, 2);
  });

  test(
    'el filtro de ciudad sigue buscando si la primera página no coincide',
    () async {
      final requested = <int>[];
      final container = ProviderContainer.test(
        overrides: [
          storeWallPageFetcherProvider.overrideWithValue(({
            required cursor,
            required limit,
          }) async {
            requested.add(cursor);
            return cursor == 0
                ? StoreWallPageDto(items: [_store('a')], nextCursor: 35)
                : StoreWallPageDto(items: [_store('b', city: 'Quillacollo')]);
          }),
        ],
      );
      final provider = storeWallProvider((
        city: 'Quillacollo',
        department: BolivianDepartment.cochabamba,
      ));
      container.listen(provider, (_, _) {});

      await Future<void>.delayed(Duration.zero);

      expect(requested, [0, 35]);
      expect(container.read(provider).items.single.id, 'b');
    },
  );

  for (final fails in [false, true]) {
    testWidgets(
      'portada oculta la sección si ${fails ? 'falla' : 'está vacía'}',
      (tester) async {
        final request = Completer<StoreWallPageDto>();
        var calls = 0;
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              storeWallPageFetcherProvider.overrideWithValue(({
                required cursor,
                required limit,
              }) {
                calls++;
                expect(cursor, 0);
                expect(limit, 10);
                return request.future;
              }),
            ],
            child: const MaterialApp(home: Scaffold(body: HomeStoreWall())),
          ),
        );

        if (fails) {
          request.completeError(StateError('Sin conexión'));
        } else {
          request.complete(const StoreWallPageDto(items: []));
        }
        await tester.pump();

        expect(calls, 1);
        expect(find.text('Tiendas para ti'), findsNothing);
        expect(find.text('Ver todas'), findsNothing);
        expect(tester.getSize(find.byType(HomeStoreWall)).height, 0);
      },
    );
  }
}
