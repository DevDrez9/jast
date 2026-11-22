import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/core/error/error_handler.dart';
import 'package:jota_store/core/push/push_service.dart';
import 'package:jota_store/core/network/dto/live_programming.dart';
import 'package:jota_store/core/network/dto/lives.dart';
import 'package:jota_store/core/network/dto/dto.dart';
import 'package:jota_store/core/network/json_utils.dart';
import 'package:jota_store/features/lives/domain/live_room_event.dart';

Json payload(String raw) => asJson(jsonDecode(raw));

void main() {
  test('B4 separa el estado de seguir de la ficha pública', () {
    final status = FollowStatusDto.fromJson(payload('{"isFollowing":true,"followersCount":123}'));
    expect(status.isFollowing, isTrue);
    expect(status.followersCount, 123);
    final publicStore = PublicStoreDto.fromJson(payload(
      '{"id":"store-1","bannerUrl":"https://cdn.example/andes.webp","followersCount":51}',
    ));
    expect(publicStore.followersCount, 51);
    expect(publicStore.toJson(), isNot(contains('isFollowing')));
  });

  test('B3 recomendados conserva el motivo y la portada', () {
    final response = RecommendedLivesDto.fromJson(payload('''
      {"data":[{"id":"live-1","matchedInterests":true,"reason":"Tienda que sigues",
      "isFollowing":true,"isReminded":false,"store":{"id":"store-1","followersCount":51,
      "bannerUrl":"https://cdn.example/andes.webp"}}],"personalized":true}
    '''));
    expect(response.personalized, isTrue);
    expect(response.data.single.reason, 'Tienda que sigues');
    expect(response.data.single.store.bannerUrl, 'https://cdn.example/andes.webp');
  });

  test('B3 stores/:id/lives usa la misma respuesta paginada', () {
    final response = LiveListDto.fromJson(payload('''
      {"data":[{"id":"live-1","status":"SCHEDULED","scheduleId":"schedule-1",
      "isFollowing":true,"isReminded":true,"store":{"id":"store-1","followersCount":51,
      "bannerUrl":"https://cdn.example/andes.webp"}}],
      "meta":{"total":1,"page":1,"limit":20,"totalPages":1}}
    '''));
    expect(response.meta.totalPages, 1);
    final live = response.data.single;
    expect(live.status, 'SCHEDULED');
    expect(live.isFollowing, isTrue);
    expect(live.isReminded, isTrue);
    expect(live.scheduleId, 'schedule-1');
    expect(live.store.followersCount, 51);
  });

  test('B3 horario y fechas administrativas inclusivas', () {
    final dto = LiveScheduleDto.fromJson(payload('''
      {"id":"schedule-1","sellerId":"store-1","title":"Colección de invierno",
      "weekdays":[1,4],"startTime":"20:00","timezone":"America/La_Paz",
      "startsOn":"2026-11-23T00:00:00.000Z","endsOn":"2026-12-31T00:00:00.000Z",
      "isActive":true,"missedCount":0}
    '''));
    expect(dto.sellerId, 'store-1');
    expect(dto.timezone, 'America/La_Paz');
    expect(dto.weekdays, [1, 4]);
    expect(dto.startTime, '20:00');
    expect(dto.startsOn, DateTime(2026, 11, 23));
    expect(dto.endsOn, DateTime(2026, 12, 31));
    expect(dto.isActive, isTrue);
    expect(dto.missedCount, 0);
  });

  test('B3 403 de seguidores conserva cantidades', () {
    final data = payload(
      '{"message":"Necesitas 50 seguidores para hacer lives","followersCount":49,"required":50}',
    );
    final request = RequestOptions(path: '/lives');
    final error = ErrorHandler.handle(DioException(requestOptions: request,
      response: Response(requestOptions: request, statusCode: 403, data: data),
      type: DioExceptionType.badResponse,
    ));
    final requirement = LiveFollowerRequirementDto.fromJson(asJson(error.errorDetails));
    expect(requirement.followersCount, 49);
    expect(requirement.required, 50);
  });

  test('Los avisos SYSTEM usan el link de live existente', () {
    final message = RemoteMessage(data: {'type': 'SYSTEM', 'link': '/lives/live-1'});
    expect(PushService.linkOf(message), '/lives/live-1');
  });

  test('Microlive emite solo el payload de live.product.stock', () {
    final event = LiveRoomEvent.decode('live.product.stock', payload('''
      {"liveId":"11111111-1111-4111-8111-111111111111",
      "productId":"22222222-2222-4222-8222-222222222222","stockAvailable":7,"reserved":2}
    ''')) as LiveProductStock;
    expect(event.liveId, '11111111-1111-4111-8111-111111111111');
    expect(event.productId, '22222222-2222-4222-8222-222222222222');
    expect(event.stockAvailable, 7);
    expect(event.reserved, 2);
    final legacy = LiveRoomEvent.decode('product.stock', {'productId': 'p', 'stockAvailable': 1}) as LiveProductStock;
    expect(legacy.reserved, isNull);
  });

  test('B3 catálogo inicial trae precio del live y reserva', () {
    final dto = LiveProductDto.fromJson(payload('''
      {"productId":"product-1","price":"100","livePrice":"75","currentPrice":"75",
      "stockAvailable":0,"stockReserved":2,"isReserved":true,"purchasable":false}
    '''));
    expect(dto.currentPrice, 75);
    expect(dto.stockReserved, 2);
    expect(dto.isReserved, isTrue);
    expect(dto.purchasable, isFalse);
  });
}
