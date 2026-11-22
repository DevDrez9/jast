// Ingresos de la tienda: `GET /stores/me/earnings?from=&to=&groupBy=`
// (`StoreEarningsDto`). Solo el dueño (rol SELLER); el encargado recibe 403.
//
// Cuenta las ventas pagadas (retenidas, en pago, liberadas o en disputa) por
// fecha de pago, en hora de Bolivia; las reembolsadas no cuentan y el
// delivery no es ingreso de la tienda.

/// `day` | `month`.
enum EarningsGroupBy {
  day,
  month;

  String get api => name;
}

/// Bloque de totales: `totals`, `byStatus.*`, cada `series[]` y cada
/// `topProducts[]` traen los mismos campos.
class EarningsTotals {
  const EarningsTotals({
    this.orders = 0,
    this.units = 0,
    this.grossSales = 0,
    this.commission = 0,
    this.netAmount = 0,
    this.costAmount = 0,
    this.profit,
    this.marginPercent,
    this.ordersWithoutCost = 0,
    this.netWithoutCost = 0,
  });

  static const zero = EarningsTotals();

  final int orders;
  final int units;

  /// Ventas brutas (productos con la oferta aplicada).
  final double grossSales;

  /// Comisión de la plataforma.
  final double commission;

  /// Ingreso neto de la tienda.
  final double netAmount;

  /// Inversión: valor de compra de lo vendido.
  final double costAmount;

  /// Ganancia real = neto − inversión, solo de las ventas con costo
  /// cargado. null si ninguna lo tiene.
  final double? profit;

  /// `profit / neto de esas ventas × 100`.
  final double? marginPercent;

  /// Ventas sin costo cargado (no entran en [profit]) y su ingreso neto.
  final int ordersWithoutCost;
  final double netWithoutCost;

  bool get isEmpty => orders == 0;

  /// Mostrar «Carga el valor de compra para ver la ganancia completa».
  bool get missingCost => ordersWithoutCost > 0;
}

/// Un punto del gráfico (`series[]`). Solo vienen los períodos con ventas.
class EarningsPoint {
  const EarningsPoint({required this.period, required this.totals});

  /// `YYYY-MM-DD` o `YYYY-MM`.
  final String period;
  final EarningsTotals totals;

  /// Inicio del período (hora local de Bolivia).
  DateTime get date {
    final p = period.split('-').map(int.parse).toList();
    return DateTime(p[0], p[1], p.length > 2 ? p[2] : 1);
  }
}

/// Fila del top de productos (los 10 con más ganancia; sin costo al final).
class EarningsTopProduct {
  const EarningsTopProduct({required this.id, required this.title, required this.totals, this.imageUrl});
  final String id;
  final String title;
  final String? imageUrl;
  final EarningsTotals totals;
}

class StoreEarnings {
  const StoreEarnings({
    required this.from,
    required this.to,
    required this.groupBy,
    required this.totals,
    required this.released,
    required this.held,
    required this.disputed,
    required this.series,
    required this.topProducts,
    this.timezone = 'America/La_Paz',
    this.currency = 'BOB',
  });

  final DateTime from;
  final DateTime to;
  final EarningsGroupBy groupBy;
  final String timezone;
  final String currency;
  final EarningsTotals totals;

  /// `byStatus.released`: ya pagado a la tienda.
  final EarningsTotals released;

  /// `byStatus.held`: retenido en escrow o en proceso de pago.
  final EarningsTotals held;

  /// `byStatus.disputed`: en disputa.
  final EarningsTotals disputed;
  final List<EarningsPoint> series;
  final List<EarningsTopProduct> topProducts;

  /// [series] con ceros en los días o meses sin ventas, para el gráfico.
  List<EarningsPoint> get filledSeries {
    final byPeriod = {for (final p in series) p.period: p};
    final out = <EarningsPoint>[];
    final start = DateTime(from.year, from.month, groupBy == EarningsGroupBy.day ? from.day : 1);
    final end = DateTime(to.year, to.month, groupBy == EarningsGroupBy.day ? to.day : 1);
    var cur = start;
    while (!cur.isAfter(end)) {
      final key = earningsPeriodKey(cur, groupBy);
      out.add(byPeriod[key] ?? EarningsPoint(period: key, totals: EarningsTotals.zero));
      cur = groupBy == EarningsGroupBy.day ? DateTime(cur.year, cur.month, cur.day + 1) : DateTime(cur.year, cur.month + 1, 1);
    }
    return out;
  }
}

/// Rango y agrupación pedidos (`?from=YYYY-MM-DD&to=YYYY-MM-DD&groupBy=`).
class EarningsQuery {
  const EarningsQuery({required this.from, required this.to, this.groupBy = EarningsGroupBy.day});

  /// Últimos [days] días hasta hoy (por defecto del backend: 30).
  factory EarningsQuery.lastDays(int days, {EarningsGroupBy groupBy = EarningsGroupBy.day}) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return EarningsQuery(from: today.subtract(Duration(days: days - 1)), to: today, groupBy: groupBy);
  }

  /// Días (fechas locales, sin hora).
  final DateTime from;
  final DateTime to;
  final EarningsGroupBy groupBy;

  String get fromParam => earningsPeriodKey(from, EarningsGroupBy.day);
  String get toParam => earningsPeriodKey(to, EarningsGroupBy.day);

  /// Query string de `GET /stores/me/earnings`.
  Map<String, dynamic> toQuery() => {'from': fromParam, 'to': toParam, 'groupBy': groupBy.api};

  /// Mismas validaciones que el backend (400): null si el rango es válido.
  String? validate() {
    if (to.isBefore(from)) return EarningsErrors.invalidRange;
    if (to.difference(from).inDays >= EarningsErrors.maxDays) return EarningsErrors.maxRange;
    return null;
  }

  EarningsQuery copyWith({DateTime? from, DateTime? to, EarningsGroupBy? groupBy}) =>
      EarningsQuery(from: from ?? this.from, to: to ?? this.to, groupBy: groupBy ?? this.groupBy);

  @override
  bool operator ==(Object other) =>
      other is EarningsQuery && other.fromParam == fromParam && other.toParam == toParam && other.groupBy == groupBy;

  @override
  int get hashCode => Object.hash(fromParam, toParam, groupBy);
}

/// Clave del período como la manda el backend: `YYYY-MM-DD` o `YYYY-MM`.
String earningsPeriodKey(DateTime d, EarningsGroupBy g) {
  String two(int v) => v.toString().padLeft(2, '0');
  return g == EarningsGroupBy.day ? '${d.year}-${two(d.month)}-${two(d.day)}' : '${d.year}-${two(d.month)}';
}

/// Errores de `GET /stores/me/earnings` (mismos textos que el backend).
abstract final class EarningsErrors {
  static const invalidRange = 'Rango de fechas inválido';
  static const maxRange = 'El rango máximo es de 366 días';
  static const ownerOnly = 'Solo el dueño de la tienda puede ver los ingresos y la ganancia';

  /// v4: 403 si el plan no tiene `EARNINGS_REPORT` (mostrar la pantalla
  /// bloqueada con un botón a los planes).
  static const planRequired = 'El reporte de ganancias es un beneficio de suscripción. Mejora tu plan para verlo.';
  static const int maxDays = 366;
}
