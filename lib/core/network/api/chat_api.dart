// GENERADO por tool/gen (openapi del back, 2026-10-22). No editar a mano:
// regenerar si cambia el backend.
//
// Los notifiers llaman a estos métodos cuando `AppEnv.useApi` es true
// (modo demo apagado en el menú ☰). En modo demo no se usan.

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../constants/app_enums.dart';
import '../../constants/enum_codec.dart';
import '../api_client.dart';
import '../api_endpoints.dart';
import '../dto/dto.dart';
import '../dto/sale_offer.dart';
import '../json_utils.dart';

final chatApiProvider = Provider<ChatApi>((ref) => ChatApi(ref.watch(apiClientProvider)));

/// Chat — chat.
class ChatApi {
  ChatApi(this._api);

  Future<bool> setArchived(String id, bool archived) async {
    final action = archived ? 'archive' : 'unarchive';
    final result = asJson(await _api.post('/chat/sessions/$id/$action'));
    return result['archived'] == archived;
  }
  final ApiClient _api;

  Future<ChatSessionDetailDto> getSession(String sessionId) async =>
      ChatSessionDetailDto.fromJson(asJson(await _api.send(
        ApiEndpoints.chatGetSession(sessionId),
      )));

  Future<MessageEntity> sendPaymentProof(String sessionId, String imageUrl) async =>
      MessageEntity.fromJson(asJson(await _api.send(
        ApiEndpoints.chatPaymentProof(sessionId),
        data: {'imageUrl': imageUrl},
      )));

  Future<void> sendPaymentQr(String sessionId) async {
    await _api.send(ApiEndpoints.chatPaymentQr(sessionId));
  }

  Future<void> markPaid(String sessionId) async {
    await _api.send(ApiEndpoints.chatMarkPaid(sessionId));
  }

  Future<SaleOfferDto> createOffer(String sessionId, int quantity, {String? variantId, String? size}) async =>
      SaleOfferDto.fromJson(asJson(await _api.send(
        ApiEndpoints.chatOffers(sessionId, method: HttpMethod.post),
        data: CreateSaleOfferRequest(quantity: quantity, variantId: variantId, size: size).toJson(),
      )));

  Future<List<SaleOfferDto>> offers(String sessionId) async => [
    for (final item in asJsonList(await _api.send(ApiEndpoints.chatOffers(sessionId, method: HttpMethod.get))))
      SaleOfferDto.fromJson(item),
  ];

  Future<SaleOfferDto> cancelOffer(String offerId) async =>
      SaleOfferDto.fromJson(asJson(await _api.send(ApiEndpoints.chatCancelOffer(offerId))));

  Future<OrderWithQrDto> payOffer(String offerId) async =>
      OrderWithQrDto.fromSaleOfferJson(asJson(await _api.send(ApiEndpoints.chatPayOffer(offerId))));

  Future<MessageEntity> sendLocation(String id, {required double lat, required double lng, String? label}) async =>
      MessageEntity.fromJson(asJson(await _api.post('/chat/$id/location', data: {
        'lat': lat,
        'lng': lng,
        if (label != null) 'label': label,
      })));


  /// Abrir (o recuperar) un chat: comprador por producto, o tienda por orden
  ///
  /// `POST /chat/sessions` — acceso: requiere `Authorization: Bearer <accessToken>` (cualquier rol).
  /// Respuesta: `ChatSessionEntity`.
  Future<ChatSessionEntity> createSession(CreateChatSessionDto body, {Options? options}) async => ChatSessionEntity.fromJson(asJson(await _api.send(ApiEndpoints.chatCreateSession, data: body.toJson(), options: options)));

  /// Listar mis conversaciones
  ///
  /// `GET /chat/sessions` — acceso: requiere `Authorization: Bearer <accessToken>` (cualquier rol).
  /// Respuesta: `ChatSessionListItemDto[]`.
  Future<List<ChatSessionListItemDto>> getMySessions({bool? archived, ChatStage? stage, String? role, Options? options}) async => [for (final e in asJsonList(await _api.send(ApiEndpoints.chatGetMySessions, query: {if (archived != null) 'archived': archived, 'stage': stage?.api, 'role': role}, options: options))) ChatSessionListItemDto.fromJson(e)];

  /// Contadores de conversaciones por etapa (badges de pestañas)
  ///
  /// `GET /chat/sessions/counts` — acceso: requiere `Authorization: Bearer <accessToken>` (cualquier rol).
  /// Respuesta: `ChatSessionCountsDto`.
  Future<ChatSessionCountsDto> getMySessionCounts({String? role, Options? options}) async => ChatSessionCountsDto.fromJson(asJson(await _api.send(ApiEndpoints.chatGetMySessionCounts, query: {'role': role}, options: options)));

  /// Total de mensajes no leídos (badge)
  ///
  /// `GET /chat/unread-count` — acceso: requiere `Authorization: Bearer <accessToken>` (cualquier rol).
  /// Respuesta: `ChatUnreadSummaryDto`.
  Future<ChatUnreadSummaryDto> getUnread({String? role, Options? options}) async => ChatUnreadSummaryDto.fromJson(asJson(await _api.send(ApiEndpoints.chatGetUnread, query: {'role': role}, options: options)));

  /// Marcar una conversación como leída
  ///
  /// `POST /chat/sessions/{sessionId}/read` — acceso: requiere `Authorization: Bearer <accessToken>` (cualquier rol).
  /// Respuesta: `ChatReadResponseDto`.
  Future<ChatReadResponseDto> markRead(String sessionId, {Options? options}) async => ChatReadResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.chatMarkRead(sessionId), options: options)));

  /// Enviar un mensaje por REST (respaldo del socket)
  ///
  /// `POST /chat/sessions/{sessionId}/messages` — acceso: requiere `Authorization: Bearer <accessToken>` (cualquier rol).
  /// Respuesta: `MessageEntity`.
  Future<MessageEntity> sendMessage(String sessionId, SendMessageBodyDto body, {Options? options}) async => MessageEntity.fromJson(asJson(await _api.send(ApiEndpoints.chatSendMessage(sessionId), data: body.toJson(), options: options)));

  /// Historial de mensajes de una conversación
  ///
  /// `GET /chat/sessions/{sessionId}/messages` — acceso: requiere `Authorization: Bearer <accessToken>` (cualquier rol).
  /// Respuesta: `MessageEntity[]`.
  Future<List<MessageEntity>> getSessionMessages(String sessionId, {int? limit, String? before, Options? options}) async => [for (final e in asJsonList(await _api.send(ApiEndpoints.chatGetSessionMessages(sessionId), query: {'limit': limit, 'before': before}, options: options))) MessageEntity.fromJson(e)];
}
