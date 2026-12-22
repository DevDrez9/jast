// GENERADO por tool/gen (openapi del back, 2026-10-22). No editar a mano:
// regenerar si cambia el backend.
//
// DTOs del backend JOTA v4: exactamente lo que manda y recibe la API.
// - Montos (`Decimal`) llegan como string → `double`; `toJson` los vuelve a
//   escribir como string ("5500.5", "200").
// - Fechas ISO-8601 UTC → `DateTime` (hora local). Una fecha obligatoria que
//   falte se lee como epoch (1970) para no romper el parseo.
// - Enums SCREAMING_SNAKE ↔ enums de la app (`enum_codec.dart`).
// - v4 documenta todas las respuestas: no queda ningún esquema inferido.
//
// La app los usa hoy como fuente del mock: `lib/core/mock/fixtures` (JSON con
// la forma del backend) → `X.fromJson` → `network/mappers` → modelos de la app.
library;

import '../../constants/app_enums.dart';
import '../../constants/enum_codec.dart';
import '../json_utils.dart';
import 'sale_offer.dart';
import 'store_discovery.dart';

export '../json_utils.dart' show Json;
export 'lives.dart';

part 'common.dart';
part 'auth.dart';
part 'account.dart';
part 'storage.dart';
part 'catalog.dart';
part 'store.dart';
part 'orders.dart';
part 'delivery.dart';
part 'featured.dart';
part 'notifications.dart';
part 'chat.dart';
part 'support.dart';
part 'reviews.dart';
part 'admin.dart';
part 'logistics.dart';
part 'plans.dart';
part 'identity.dart';
part 'shifts.dart';

// ── helpers de parseo ──
int? _intN(dynamic v) => v == null ? null : asInt(v);
double? _dblN(dynamic v) => v == null ? null : asDouble(v);
bool? _boolN(dynamic v) => v is bool ? v : null;
DateTime _date(dynamic v) => asDate(v) ?? DateTime.fromMillisecondsSinceEpoch(0);
List<dynamic> _list(dynamic v) => v is List ? v : const [];
String? _dateOut(DateTime? v) => v?.toUtc().toIso8601String();

/// Monto como lo manda el backend: `5500.5` → "5500.5", `200.0` → "200".
String? _money(double? v) {
  if (v == null) return null;
  return v == v.truncateToDouble() ? v.toInt().toString() : v.toString();
}

/// Igual que el backend: monto `Decimal` como string.
String moneyToApi(double v) => _money(v)!;
