import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../config/app_env.dart';
import '../constants/app_enums.dart';
import '../constants/enum_codec.dart';
import '../error/app_exception.dart';
import '../network/api/delivery_api.dart';
import '../network/dto/dto.dart';
import 'logistics_provider.dart';
import 'orders_provider.dart';

/// Agrupación de la pestaña «Ganancias» del repartidor.
enum RiderEarningsGroupBy { day, week }

/// Rango y agrupación de `GET /delivery/me/earnings` (fechas de Bolivia,
/// `YYYY-MM-DD`, máximo 366 días).
class RiderEarningsQuery {
  const RiderEarningsQuery({required this.from, required this.to, this.groupBy = RiderEarningsGroupBy.day});

  /// Últimos [days] días contando hoy.
  factory RiderEarningsQuery.lastDays(int days, {RiderEarningsGroupBy groupBy = RiderEarningsGroupBy.day}) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return RiderEarningsQuery(from: today.subtract(Duration(days: days - 1)), to: today, groupBy: groupBy);
  }

  /// Mes calendario ([monthsAgo] = 0 es el mes actual, hasta hoy).
  factory RiderEarningsQuery.month(int monthsAgo, {RiderEarningsGroupBy groupBy = RiderEarningsGroupBy.day}) {
    final now = DateTime.now();
    final first = DateTime(now.year, now.month - monthsAgo, 1);
    final last = monthsAgo == 0 ? DateTime(now.year, now.month, now.day) : DateTime(first.year, first.month + 1, 0);
    return RiderEarningsQuery(from: first, to: last, groupBy: groupBy);
  }

  final DateTime from;
  final DateTime to;
  final RiderEarningsGroupBy groupBy;

  RiderEarningsQuery withGroupBy(RiderEarningsGroupBy g) => RiderEarningsQuery(from: from, to: to, groupBy: g);

  static String ymd(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  @override
  bool operator ==(Object other) =>
      other is RiderEarningsQuery && ymd(other.from) == ymd(from) && ymd(other.to) == ymd(to) && other.groupBy == groupBy;

  @override
  int get hashCode => Object.hash(ymd(from), ymd(to), groupBy);
}

/// Rango elegido en la pestaña (por defecto, últimos 30 días por día).
final riderEarningsQueryProvider = StateProvider<RiderEarningsQuery>((ref) => RiderEarningsQuery.lastDays(30));

/// `GET /delivery/me/earnings?from=&to=&groupBy=` (rol DELIVERY). Al
/// repartidor se le paga **fuera de la app**: `fees` es el delivery que se
/// cobró al comprador en sus envíos, no un saldo.
final riderEarningsProvider = FutureProvider.autoDispose.family<RiderEarningsDto, RiderEarningsQuery>((ref, q) async {
  if (AppEnv.useApi) {
    return ref.read(deliveryApiProvider).myEarnings(
          from: RiderEarningsQuery.ymd(q.from),
          to: RiderEarningsQuery.ymd(q.to),
          groupBy: q.groupBy.name,
        );
  }
  await Future<void>.delayed(const Duration(milliseconds: 350));
  final rider = ref.read(currentRiderProvider);
  return RiderEarningsDto.fromJson(mockRiderEarnings(
    query: q,
    riderId: rider?.id ?? '',
    riderType: rider?.riderType ?? RiderType.standard,
    shipments: ref.read(shipmentsProvider),
  ));
});

/// Mock con la forma del back: los envíos del demo que tocó este
/// repartidor más un historial fijo (misma semilla por repartidor y día)
/// para que el gráfico tenga actividad.
Json mockRiderEarnings({
  required RiderEarningsQuery query,
  required String riderId,
  required RiderType riderType,
  required List<Shipment> shipments,
}) {
  if (query.from.isAfter(query.to)) throw ValidationException('Rango de fechas inválido');
  if (query.to.difference(query.from).inDays > 365) throw ValidationException('El rango máximo es de 366 días');
  final days = query.to.difference(query.from).inDays + 1;
  final buckets = <String, Map<String, num>>{};
  DateTime keyDate(DateTime d) {
    final day = DateTime(d.year, d.month, d.day);
    return query.groupBy == RiderEarningsGroupBy.week ? day.subtract(Duration(days: day.weekday - 1)) : day;
  }

  Map<String, num> bucket(DateTime d) => buckets.putIfAbsent(
        RiderEarningsQuery.ymd(keyDate(d)),
        () => {'deliveries': 0, 'pickups': 0, 'dropoffs': 0, 'pickupStops': 0, 'priorityDeliveries': 0, 'fees': 0, 'priorityFees': 0, 'failed': 0},
      );
  bool inRange(DateTime? d) {
    if (d == null) return false;
    final day = DateTime(d.year, d.month, d.day);
    return !day.isBefore(query.from) && !day.isAfter(query.to);
  }

  void add(Map<String, num> b, String k, num v) => b[k] = (b[k] ?? 0) + v;

  // Envíos reales del demo.
  for (final s in shipments) {
    if (s.dropoffRiderId == riderId && s.status == DeliveryStatus.delivered && inRange(s.deliveredAt)) {
      final b = bucket(s.deliveredAt!);
      add(b, 'deliveries', 1);
      add(b, 'dropoffs', 1);
      add(b, 'fees', s.deliveryFee);
      if (s.isPriority) {
        add(b, 'priorityDeliveries', 1);
        add(b, 'priorityFees', s.deliveryFee);
      }
    }
    if (s.pickupRiderId == riderId && inRange(s.pickedUpAt)) {
      add(bucket(s.pickedUpAt!), s.isPriority ? 'pickups' : 'pickupStops', 1);
    }
    if (s.dropoffRiderId == riderId && s.status == DeliveryStatus.failedDelivery && inRange(s.updatedAt ?? s.createdAt)) {
      add(bucket(s.updatedAt ?? s.createdAt), 'failed', 1);
    }
  }

  // Historial fijo de ejemplo (días anteriores a hoy, lunes a sábado).
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final priority = riderType == RiderType.priority;
  for (var i = 0; i < days; i++) {
    final day = query.from.add(Duration(days: i));
    if (!day.isBefore(today) || day.weekday == DateTime.sunday) continue;
    final rnd = Random(Object.hash(riderId, RiderEarningsQuery.ymd(day)));
    if (rnd.nextInt(10) < 2) continue; // días libres
    final b = bucket(day);
    final delivered = priority ? 2 + rnd.nextInt(5) : 4 + rnd.nextInt(8);
    final prio = priority ? delivered : rnd.nextInt(2);
    add(b, 'deliveries', delivered);
    add(b, 'dropoffs', delivered);
    add(b, 'priorityDeliveries', prio);
    add(b, 'pickups', priority ? delivered : 0);
    add(b, 'pickupStops', priority ? 0 : 3 + rnd.nextInt(6));
    add(b, 'fees', (delivered - prio) * 15 + prio * 25);
    add(b, 'priorityFees', prio * 25);
    add(b, 'failed', rnd.nextInt(12) == 0 ? 1 : 0);
  }

  final keys = buckets.keys.toList()..sort();
  final totals = <String, num>{'deliveries': 0, 'pickups': 0, 'dropoffs': 0, 'pickupStops': 0, 'priorityDeliveries': 0, 'fees': 0, 'priorityFees': 0, 'failed': 0};
  final items = <Json>[];
  for (final k in keys) {
    final b = buckets[k]!;
    final active = b.entries.any((e) => e.value != 0);
    if (!active) continue;
    for (final e in b.entries) {
      totals[e.key] = (totals[e.key] ?? 0) + e.value;
    }
    items.add({
      'period': k,
      for (final e in b.entries) e.key: e.key == 'fees' || e.key == 'priorityFees' ? _money(e.value) : e.value.toInt(),
    });
  }
  // Bolivia es UTC-4: el rango llega como instantes UTC.
  final fromUtc = DateTime.utc(query.from.year, query.from.month, query.from.day, 4);
  final toUtc = DateTime.utc(query.to.year, query.to.month, query.to.day + 1, 3, 59, 59, 999);
  return {
    'from': fromUtc.toIso8601String(),
    'to': toUtc.toIso8601String(),
    'groupBy': query.groupBy.name,
    'timezone': 'America/La_Paz',
    'currency': 'BOB',
    'riderType': riderType.api,
    'paidOutsideApp': true,
    for (final e in totals.entries) e.key: e.key == 'fees' || e.key == 'priorityFees' ? _money(e.value) : e.value.toInt(),
    'items': items,
  };
}

String _money(num v) => v == v.truncateToDouble() ? v.toInt().toString() : v.toStringAsFixed(2);

/// Un período de la serie con todos los días/semanas del rango (los que no
/// tienen actividad van en cero), para el gráfico.
class RiderEarningsPoint {
  const RiderEarningsPoint(this.date, this.item);
  final DateTime date;
  final RiderEarningsItemDto? item;
  int get deliveries => item?.deliveries ?? 0;
  double get fees => item?.fees ?? 0;
}

extension RiderEarningsDtoX on RiderEarningsDto {
  bool get isEmpty => deliveries == 0 && pickups == 0 && pickupStops == 0 && failed == 0;

  /// Serie completa del rango pedido ([q]): `items` solo trae los períodos
  /// con actividad.
  List<RiderEarningsPoint> filled(RiderEarningsQuery q) {
    final byPeriod = {for (final i in items) i.period: i};
    final week = q.groupBy == RiderEarningsGroupBy.week;
    var cursor = week ? q.from.subtract(Duration(days: q.from.weekday - 1)) : q.from;
    final out = <RiderEarningsPoint>[];
    while (!cursor.isAfter(q.to)) {
      out.add(RiderEarningsPoint(cursor, byPeriod[RiderEarningsQuery.ymd(cursor)]));
      cursor = DateTime(cursor.year, cursor.month, cursor.day + (week ? 7 : 1));
    }
    return out;
  }
}
