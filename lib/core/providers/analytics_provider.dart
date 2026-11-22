import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../../features/catalog/presentation/models/catalog_mock_data.dart';
import '../config/app_env.dart';
import '../constants/app_enums.dart';
import '../network/api/analytics_api.dart';
import '../network/dto/dto.dart';

// Conteo de vistas (`POST /analytics/views { type, id }`): 1 por visitante
// cada 30 min; no cuentan el dueño ni sus encargados. Se envía sin bloquear
// la UI y se ignoran los errores (incluido el 429, 60/min). Con la API el
// conteo real lo lleva el backend; aquí solo se evita mandar repetidos.

const Duration kViewDedupWindow = Duration(minutes: 30);

class ViewsNotifier extends StateNotifier<Map<String, int>> {
  ViewsNotifier(this._ref) : super(const {});

  final Ref _ref;

  final Map<String, DateTime> _lastSeen = {};

  /// Registra la vista si corresponde. [ownerSellerId] es la tienda del
  /// producto o la tienda visitada.
  void record(ViewTarget type, String id, {required String ownerSellerId}) {
    if (ownerSellerId == CatalogMockData.currentSellerId) return; // dueño o encargado
    final key = '${type.name}:$id';
    final last = _lastSeen[key];
    final now = DateTime.now();
    if (last != null && now.difference(last) < kViewDedupWindow) return;
    _lastSeen[key] = now;
    if (AppEnv.useApi) {
      _ref.read(analyticsApiProvider).record(RecordViewDto(type: type, id: id)).catchError((_) => const RecordViewResponseDto(counted: false));
      return;
    }
    state = {...state, key: (state[key] ?? 0) + 1};
  }

  int extraFor(ViewTarget type, String id) => state['${type.name}:$id'] ?? 0;
}

final viewsProvider = StateNotifierProvider<ViewsNotifier, Map<String, int>>((ref) => ViewsNotifier(ref));
