import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../../features/catalog/presentation/models/catalog_mock_data.dart';
import '../config/app_env.dart';
import '../constants/app_enums.dart';
import '../constants/enum_codec.dart';
import '../error/app_exception.dart';
import '../mock/fixtures/account_fixtures.dart';
import '../mock/mock_seeds.dart';
import '../network/api/admin_orders_api.dart';
import '../network/api_call.dart';
import '../network/dto/dto.dart';
import '../network/mappers/social_dto_mappers.dart';
import '../utils/formatters.dart';
import 'orders_provider.dart';
import 'support_provider.dart';

/// Filtros del buscador de órdenes del admin (`GET /admin/orders`).
class AdminOrderFilter {
  const AdminOrderFilter({this.q = '', this.status, this.paymentStatus, this.from, this.to, this.payoutFailed = false});

  /// Solo órdenes con el pago a la tienda fallido (`payoutFailed=true`).
  final bool payoutFailed;

  /// Código (`#JST-…`, id o sus primeros caracteres), id del pago o del
  /// envío, correo o celular del comprador o de la tienda, o nombre de la tienda.
  final String q;
  final DeliveryStatus? status;
  final PaymentStatus? paymentStatus;

  /// Fecha de creación (hora de Bolivia).
  final DateTime? from;
  final DateTime? to;

  bool get isEmpty => q.trim().isEmpty && status == null && paymentStatus == null && from == null && to == null && !payoutFailed;

  AdminOrderFilter copyWith({
    String? q,
    DeliveryStatus? status,
    PaymentStatus? paymentStatus,
    DateTime? from,
    DateTime? to,
    bool? payoutFailed,
    bool clearStatus = false,
    bool clearPayment = false,
    bool clearDates = false,
  }) =>
      AdminOrderFilter(
        q: q ?? this.q,
        status: clearStatus ? null : (status ?? this.status),
        paymentStatus: clearPayment ? null : (paymentStatus ?? this.paymentStatus),
        from: clearDates ? null : (from ?? this.from),
        to: clearDates ? null : (to ?? this.to),
        payoutFailed: payoutFailed ?? this.payoutFailed,
      );
}

class AdminOrdersState {
  const AdminOrdersState({
    this.filter = const AdminOrderFilter(),
    this.rows = const [],
    this.total = 0,
    this.page = 0,
    this.loading = false,
    this.error,
  });

  final AdminOrderFilter filter;
  final List<AdminOrderListItemDto> rows;
  final int total;
  final int page;
  final bool loading;
  final String? error;

  bool get hasMore => rows.length < total;

  AdminOrdersState copyWith({
    AdminOrderFilter? filter,
    List<AdminOrderListItemDto>? rows,
    int? total,
    int? page,
    bool? loading,
    String? error,
    bool clearError = false,
  }) =>
      AdminOrdersState(
        filter: filter ?? this.filter,
        rows: rows ?? this.rows,
        total: total ?? this.total,
        page: page ?? this.page,
        loading: loading ?? this.loading,
        error: clearError ? null : (error ?? this.error),
      );
}

/// Buscador de órdenes del admin: 20 por página, «Cargar más».
class AdminOrdersNotifier extends StateNotifier<AdminOrdersState> {
  AdminOrdersNotifier(this._ref) : super(const AdminOrdersState()) {
    search(const AdminOrderFilter());
  }

  final Ref _ref;
  static const limit = 20;

  Future<void> search(AdminOrderFilter filter) async {
    state = state.copyWith(filter: filter, loading: true, clearError: true);
    try {
      final page = await _fetch(filter, 1);
      if (!mounted) return;
      state = state.copyWith(rows: page.data, total: page.total, page: 1, loading: false);
    } catch (e) {
      if (mounted) state = state.copyWith(rows: const [], total: 0, page: 0, loading: false, error: apiErrorText(e));
    }
  }

  Future<void> loadMore() async {
    if (state.loading || !state.hasMore) return;
    state = state.copyWith(loading: true, clearError: true);
    try {
      final page = await _fetch(state.filter, state.page + 1);
      if (!mounted) return;
      state = state.copyWith(rows: [...state.rows, ...page.data], total: page.total, page: state.page + 1, loading: false);
    } catch (e) {
      if (mounted) state = state.copyWith(loading: false, error: apiErrorText(e));
    }
  }

  Future<void> refresh() => search(state.filter);

  Future<AdminOrderPageDto> _fetch(AdminOrderFilter f, int page) async {
    if (f.from != null && f.to != null && f.from!.isAfter(f.to!)) {
      throw ValidationException('Rango de fechas inválido');
    }
    if (AppEnv.useApi) {
      return _ref.read(adminOrdersApiProvider).search(
            q: f.q.trim().isEmpty ? null : orderSearchQuery(f.q),
            status: f.status,
            paymentStatus: f.paymentStatus,
            from: f.from == null ? null : _ymd(f.from!),
            to: f.to == null ? null : _ymd(f.to!),
            payoutFailed: f.payoutFailed ? true : null,
            page: page,
            limit: limit,
          );
    }
    await Future<void>.delayed(const Duration(milliseconds: 300));
    return AdminOrderPageDto.fromJson(_mockPage(f, page));
  }

  static String _ymd(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// Mock con la forma del back a partir de las órdenes del demo.
  Json _mockPage(AdminOrderFilter f, int page) {
    final orders = _ref.read(ordersProvider);
    final shipments = {for (final s in _ref.read(shipmentsProvider)) s.id: s};
    final intents = {for (final i in _ref.read(paymentIntentsProvider)) i.id: i};
    final tickets = _ref.read(supportTicketsProvider);
    final q = f.q.trim().toLowerCase();
    final code = orderSearchQuery(f.q).toLowerCase();

    String? email(String userId) => AccountFixtures.userById(userId)?['email'] as String?;
    String? phone(String userId) => AccountFixtures.userById(userId)?['phone'] as String?;
    String digits(String? v) => (v ?? '').replaceAll(RegExp(r'[^0-9]'), '');

    bool matches(Order o) {
      if (f.status != null && o.deliveryStatus != f.status) return false;
      if (f.paymentStatus != null && o.paymentStatus != f.paymentStatus) return false;
      if (f.payoutFailed && !o.payoutFailed) return false;
      final day = DateTime(o.createdAt.year, o.createdAt.month, o.createdAt.day);
      if (f.from != null && day.isBefore(DateTime(f.from!.year, f.from!.month, f.from!.day))) return false;
      if (f.to != null && day.isAfter(DateTime(f.to!.year, f.to!.month, f.to!.day))) return false;
      if (q.isEmpty) return true;
      final store = CatalogMockData.sellerOf(o.sellerId)?.storeName ?? o.storeName ?? '';
      final shortCode = formatOrderCode(o.id).substring(5).toLowerCase();
      final qDigits = digits(q);
      return o.id.toLowerCase().startsWith(code) ||
          shortCode.startsWith(code) ||
          o.paymentIntentId.toLowerCase() == q ||
          o.shipmentId.toLowerCase() == q ||
          (email(o.buyerId)?.toLowerCase().contains(q) ?? false) ||
          (qDigits.length >= 6 && digits(phone(o.buyerId)).endsWith(qDigits)) ||
          store.toLowerCase().contains(q) ||
          o.buyerName.toLowerCase().contains(q);
    }

    final found = orders.where(matches).toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final slice = found.skip((page - 1) * limit).take(limit);
    Json row(Order o) {
      final s = shipments[o.shipmentId];
      final i = intents[o.paymentIntentId];
      final first = o.items.isEmpty ? null : o.items.first.product;
      final openTicket = tickets.where((t) => t.orderId == o.id && t.isOpen).map((t) => t.id).firstOrNull;
      return {
        'id': o.id,
        'createdAt': o.createdAt.toUtc().toIso8601String(),
        'totalAmount': o.totalAmount.toString(),
        'quantity': o.unitCount,
        'size': o.size,
        'serviceFeeAmount': o.serviceFeeAmount.toString(),
        'deliveryStatus': o.deliveryStatus.api,
        'paymentStatus': o.paymentStatus.api,
        'confirmationDeadline': o.confirmationDeadline?.toUtc().toIso8601String(),
        'paymentIntentId': o.paymentIntentId,
        'shipmentId': o.shipmentId,
        'product': first == null
            ? null
            : {'id': first.id, 'title': first.title, 'imageUrl': first.coverImage, 'status': first.status.api},
        'seller': {
          'id': o.sellerId,
          'storeName': CatalogMockData.sellerOf(o.sellerId)?.storeName ?? o.storeName ?? 'Tienda',
          'logoUrl': null,
          'email': null,
          'phone': null,
        },
        'buyer': {
          'id': o.buyerId,
          'userId': o.buyerId,
          'displayName': o.buyerName.isEmpty ? MockSeeds.userName(o.buyerId) : o.buyerName,
          'email': email(o.buyerId),
          'phone': phone(o.buyerId),
        },
        'shipment': s == null
            ? null
            : {
                'id': s.id,
                'status': s.status.api,
                'deliveryType': s.deliveryType.api,
                'isIntercity': s.isIntercity,
                'deliveryFee': s.deliveryFee.toString(),
                'intercityFee': s.intercityFee.toString(),
                'deliveredAt': s.deliveredAt?.toUtc().toIso8601String(),
                'destCity': s.destCity,
              },
        'paymentIntent': i == null
            ? null
            : {
                'id': i.id,
                'status': i.status.api,
                'totalAmount': i.totalAmount.toString(),
                'paidAt': i.paidAt?.toUtc().toIso8601String(),
                'qrExpiresAt': i.qrExpiresAt.toUtc().toIso8601String(),
              },
        'openTicketId': openTicket,
      };
    }

    return {'data': [for (final o in slice) row(o)], 'total': found.length, 'page': page, 'limit': limit};
  }
}

final adminOrdersProvider = StateNotifierProvider.autoDispose<AdminOrdersNotifier, AdminOrdersState>((ref) => AdminOrdersNotifier(ref));

/// Detalle del admin (`GET /admin/orders/:id`): carga la orden en
/// [ordersProvider] y devuelve sus disputas (la más reciente primero). En
/// el demo, las disputas salen de los tickets de soporte.
final adminOrderDetailProvider = FutureProvider.autoDispose.family<List<SupportTicket>, String>((ref, orderId) async {
  final result = await ref.read(ordersProvider.notifier).loadAdminOrder(orderId);
  final support = ref.read(supportTicketsProvider.notifier);
  if (AppEnv.useMock) {
    return ref.read(supportTicketsProvider).where((t) => t.orderId == orderId).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }
  final order = result.order;
  final tickets = [
    for (final t in result.tickets)
      t.toDomain(userName: order?.buyerName ?? 'Comprador', shopName: order?.storeName, amount: order?.totalAmount),
  ];
  support.upsert(tickets);
  return tickets;
});
