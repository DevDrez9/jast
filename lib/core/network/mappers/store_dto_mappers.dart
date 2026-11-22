import '../../constants/app_enums.dart';
import '../../providers/featured_provider.dart';
import '../../providers/staff_provider.dart';
import '../dto/dto.dart';
import '../../models/earnings_models.dart';
import 'people.dart';

// DTOs de la tienda (destacados y encargados) → modelos de la app.

extension FeaturedRateEntityMapper on FeaturedRateEntity {
  FeaturedRate toDomain() => FeaturedRate(
        id: id,
        target: target,
        department: department,
        pricePerDay: pricePerDay,
        maxSlots: maxSlots,
        minDays: minDays,
        maxDays: maxDays,
        isActive: isActive,
      );
}

UpsertFeaturedRateDto upsertFeaturedRateDtoFrom(FeaturedRate r) => UpsertFeaturedRateDto(
      target: r.target,
      department: r.department,
      pricePerDay: r.pricePerDay,
      maxSlots: r.maxSlots,
      minDays: r.minDays,
      maxDays: r.maxDays,
      isActive: r.isActive,
    );

extension FeaturedPlacementEntityMapper on FeaturedPlacementEntity {
  /// [fallbackDepartment]: si la compra fue para todo el país
  /// (`department` null), el de la tienda.
  FeaturedPlacement toDomain({BolivianDepartment fallbackDepartment = BolivianDepartment.laPaz}) => FeaturedPlacement(
        id: id,
        sellerId: sellerId,
        target: target,
        productId: productId,
        days: days,
        startsAt: startsAt,
        amount: amount,
        // v4: null en los destacados de premio.
        paymentIntentId: paymentIntentId ?? '',
        createdAt: createdAt,
        department: department ?? fallbackDepartment,
        status: status,
        refundedAmount: refundedAmount,
        creditId: creditId,
        isReward: isReward,
      );
}

CreatePlacementDto createPlacementDtoFrom({
  required FeaturedTarget target,
  String? productId,
  DateTime? startsAt,
  required int days,
}) =>
    CreatePlacementDto(target: target, productId: productId, startsAt: startsAt, days: days);

extension StoreStaffEntityMapper on StoreStaffEntity {
  StaffMember toDomain() => StaffMember(
        id: id,
        userId: userId,
        name: user.displayName.isNotEmpty ? user.displayName : displayNameFromEmail(user.email, phone: user.phone, fallback: 'Encargado'),
        email: user.email,
        phone: user.phone,
        isActive: isActive,
        canPrepareOrders: canPrepareOrders,
        createdAt: createdAt,
      );
}

CreateStaffDto createStaffDtoFrom({
  required String email,
  String? phone,
  String? password,
  String? displayName,
  bool canPrepareOrders = false,
}) =>
    CreateStaffDto(email: email, phone: phone, password: password, displayName: displayName, canPrepareOrders: canPrepareOrders);

extension StaffMetricsItemDtoMapper on StaffMetricsItemDto {
  StaffMetrics toDomain() => StaffMetrics(
        name: displayName,
        isOwner: role == 'OWNER',
        messages: totals.replies,
        conversations: totals.answeredChats,
        avgResponseSec: totals.avgResponseSec ?? 0,
        activeHours: totals.activeHours,
        repliesPerActiveHour: totals.repliesPerActiveHour,
        maxRepliesInAnHour: totals.maxRepliesInAnHour,
        buckets: [for (final b in series) b.replies],
      );
}

extension StaffMetricsResponseDtoMapper on StaffMetricsResponseDto {
  /// Un ítem por encargado (y el dueño), más mensajes primero.
  List<StaffMetrics> toDomain() => [for (final i in items) i.toDomain()];
}

/// `GET /admin/featured/revenue` (v3: `days[{ date, amount, count }]`, el
/// día en hora de Bolivia como `YYYY-MM-DD`).
extension FeaturedRevenueDtoMapper on FeaturedRevenueDto {
  FeaturedRevenue toDomain() => FeaturedRevenue(
        from: from,
        to: to,
        total: total,
        count: count,
        days: [
          for (final d in days)
            if (DateTime.tryParse(d.date) case final date?) (date: date, amount: d.amount, count: d.count),
        ],
      );
}

// ── Ingresos (GET /stores/me/earnings) ─────────────────────────────────

extension EarningsTotalsDtoMapper on EarningsTotalsDto {
  EarningsTotals toDomain() => EarningsTotals(
        orders: orders,
        units: units,
        grossSales: grossSales,
        commission: commission,
        netAmount: netAmount,
        costAmount: costAmount,
        profit: profit,
        marginPercent: marginPercent,
        ordersWithoutCost: ordersWithoutCost,
        netWithoutCost: netWithoutCost,
      );
}

extension StoreEarningsDtoMapper on EarningsResponseDto {
  StoreEarnings toDomain() => StoreEarnings(
        from: from,
        to: to,
        groupBy: groupBy == 'month' ? EarningsGroupBy.month : EarningsGroupBy.day,
        timezone: timezone,
        currency: currency,
        totals: totals.toDomain(),
        released: byStatus.released.toDomain(),
        held: byStatus.held.toDomain(),
        disputed: byStatus.disputed.toDomain(),
        series: [
          for (final s in series)
            EarningsPoint(
              period: s.period,
              totals: EarningsTotals(
                orders: s.orders,
                units: s.units,
                grossSales: s.grossSales,
                commission: s.commission,
                netAmount: s.netAmount,
                costAmount: s.costAmount,
                profit: s.profit,
                marginPercent: s.marginPercent,
                ordersWithoutCost: s.ordersWithoutCost,
                netWithoutCost: s.netWithoutCost,
              ),
            ),
        ],
        topProducts: [
          for (final p in topProducts)
            EarningsTopProduct(
              id: p.id,
              title: p.title,
              imageUrl: p.imageUrl,
              totals: EarningsTotals(
                orders: p.orders,
                units: p.units,
                grossSales: p.grossSales,
                commission: p.commission,
                netAmount: p.netAmount,
                costAmount: p.costAmount,
                profit: p.profit,
                marginPercent: p.marginPercent,
                ordersWithoutCost: p.ordersWithoutCost,
                netWithoutCost: p.netWithoutCost,
              ),
            ),
        ],
      );
}
