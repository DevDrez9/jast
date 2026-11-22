import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'admin_provider.dart';
import '../auth/auth_provider.dart';
import '../config/app_env.dart';
import '../mock/mock_seeds.dart';
import '../network/api/staff_api.dart';
import '../network/api_call.dart';
import '../network/dto/dto.dart';
import '../network/mappers/store_dto_mappers.dart';

// Encargados de tienda (`/stores/staff`): el dueño agrega hasta 4 activos.
// Responden el chat de la tienda y, con `canPrepareOrders`, marcan pedidos
// como listos. Con la API: `GET/POST/PATCH/DELETE /stores/staff` y las
// métricas de `/stores/staff/metrics` y `/stores/staff/me/metrics`.

const int kMaxActiveStaff = 4;

class StaffMember {
  const StaffMember({
    required this.id,
    required this.userId,
    required this.name,
    required this.email,
    required this.createdAt,
    this.phone,
    this.isActive = true,
    this.canPrepareOrders = false,
  });

  final String id;
  final String userId;
  final String name;
  final String email;
  final String? phone;
  final bool isActive;
  final bool canPrepareOrders;
  final DateTime createdAt;

  StaffMember copyWith({bool? isActive, bool? canPrepareOrders}) => StaffMember(
        id: id,
        userId: userId,
        name: name,
        email: email,
        phone: phone,
        createdAt: createdAt,
        isActive: isActive ?? this.isActive,
        canPrepareOrders: canPrepareOrders ?? this.canPrepareOrders,
      );
}

/// Desempeño (`GET /stores/staff/metrics`, `StaffMetricsItemDto` v3):
/// mensajes respondidos (`replies`), conversaciones atendidas
/// (`answeredChats`) y tiempo de respuesta. Las respuestas automáticas no
/// cuentan.
class StaffMetrics {
  const StaffMetrics({
    required this.name,
    required this.messages,
    required this.conversations,
    required this.avgResponseSec,
    required this.buckets,
    this.isOwner = false,
    this.activeHours = 0,
    this.repliesPerActiveHour = 0,
    this.maxRepliesInAnHour = 0,
  });

  /// `displayName` del encargado o del dueño.
  final String name;

  /// `role == OWNER`.
  final bool isOwner;

  /// `totals.replies`.
  final int messages;

  /// `totals.answeredChats`.
  final int conversations;

  /// `totals.avgResponseSec` (0 si no respondió nada).
  final int avgResponseSec;
  final int activeHours;
  final double repliesPerActiveHour;
  final int maxRepliesInAnHour;

  /// Mensajes por hora (24) o por día, según la granularidad.
  final List<int> buckets;
}

enum MetricsRange { today, week, month }

enum MetricsGranularity { hour, day }

class StaffNotifier extends StateNotifier<List<StaffMember>> {
  StaffNotifier(this._ref, {bool loggedIn = false}) : super(AppEnv.useMock ? MockSeeds.staff() : const []) {
    if (AppEnv.useApi && loggedIn) load();
  }

  final Ref _ref;
  int _seq = 3;

  StaffApi get _api => _ref.read(staffApiProvider);

  /// GET /stores/staff (solo el dueño; al resto le responde 403).
  Future<void> load() async {
    if (AppEnv.useMock) return;
    try {
      final list = [for (final m in await _api.list()) m.toDomain()];
      if (mounted) state = list;
    } catch (_) {}
  }

  int get activeCount => state.where((m) => m.isActive).length;

  /// POST /stores/staff { email, phone?, password?, canPrepareOrders? }:
  /// crea la cuenta con rol STORE_MANAGER o vincula una existente por correo.
  Future<String?> add({required String email, String? phone, String? password, bool canPrepareOrders = false}) async {
    final mail = email.trim().toLowerCase();
    if (activeCount >= kMaxActiveStaff) return 'Puedes tener hasta $kMaxActiveStaff encargados activos';
    if (AppEnv.useApi) {
      final error = await apiTry(() => _api.create(createStaffDtoFrom(email: mail, phone: phone, password: password, canPrepareOrders: canPrepareOrders)));
      if (error == null) await load();
      return error;
    }
    if (state.any((m) => m.email.toLowerCase() == mail)) return 'Ese correo ya es encargado de tu tienda';
    String? existingId;
    String name = mail.split('@').first;
    for (final u in _ref.read(adminUsersProvider)) {
      if (u.contact.toLowerCase() == mail) {
        existingId = u.id;
        name = u.name;
      }
    }
    if (existingId == null && (password == null || password.length < 8)) {
      return 'Para una cuenta nueva, define una contraseña de al menos 8 caracteres';
    }
    state = [
      ...state,
      StaffMember(
        id: 'staff_${_seq++}',
        userId: existingId ?? 'user_s$_seq',
        name: name,
        email: mail,
        phone: phone,
        canPrepareOrders: canPrepareOrders,
        createdAt: DateTime.now(),
      ),
    ];
    return null;
  }

  /// PATCH /stores/staff/:id { isActive?, canPrepareOrders? }. Al
  /// desactivarlo pierde el acceso y su chat se cierra al instante.
  Future<String?> update(String id, {bool? isActive, bool? canPrepareOrders}) async {
    if (AppEnv.useApi) {
      final error = await apiTry(() => _api.update(id, UpdateStaffDto(isActive: isActive, canPrepareOrders: canPrepareOrders)));
      if (error == null) await load();
      return error;
    }
    StaffMember? m;
    for (final x in state) {
      if (x.id == id) m = x;
    }
    if (m == null) return 'Encargado no encontrado';
    if (isActive == true && !m.isActive && activeCount >= kMaxActiveStaff) {
      return 'Puedes tener hasta $kMaxActiveStaff encargados activos';
    }
    state = [for (final x in state) x.id == id ? x.copyWith(isActive: isActive, canPrepareOrders: canPrepareOrders) : x];
    return null;
  }

  /// DELETE /stores/staff/:id.
  Future<String?> remove(String id) async {
    if (AppEnv.useApi) {
      final error = await apiTry(() => _api.remove(id));
      if (error == null) state = state.where((m) => m.id != id).toList();
      return error;
    }
    state = state.where((m) => m.id != id).toList();
    return null;
  }
}

final storeStaffProvider = StateNotifierProvider<StaffNotifier, List<StaffMember>>((ref) {
  final scope = ref.watch(sessionScopeProvider);
  return StaffNotifier(ref, loggedIn: scope != null);
});

/// Métricas pedidas a la API: [mine] = las del encargado logueado
/// (`/stores/staff/me/metrics`); si no, las del encargado [staffUserId]
/// para el dueño (`/stores/staff/metrics?staffUserId=`).
typedef StaffMetricsKey = ({bool mine, String? staffUserId, MetricsRange range, MetricsGranularity granularity});

final staffMetricsProvider = FutureProvider.autoDispose.family<StaffMetrics?, StaffMetricsKey>((ref, k) async {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final from = switch (k.range) {
    MetricsRange.today => today,
    MetricsRange.week => today.subtract(const Duration(days: 6)),
    MetricsRange.month => today.subtract(const Duration(days: 29)),
  };
  final api = ref.read(staffApiProvider);
  final granularity = k.granularity == MetricsGranularity.hour ? 'hour' : 'day';
  final fromParam = from.toUtc().toIso8601String();
  final toParam = now.toUtc().toIso8601String();
  final dto = k.mine
      ? await api.myMetrics(from: fromParam, to: toParam, granularity: granularity)
      : await api.metrics(from: fromParam, to: toParam, granularity: granularity, staffUserId: k.staffUserId);
  final list = dto.toDomain();
  return list.isEmpty ? null : list.first;
});

/// Métricas mock, estables por nombre (para que no salten al redibujar).
StaffMetrics mockMetricsFor(String name, MetricsRange range, MetricsGranularity granularity) {
  final seed = name.codeUnits.fold<int>(7, (s, c) => (s * 31 + c) % 9973);
  final days = switch (range) {
    MetricsRange.today => 1,
    MetricsRange.week => 7,
    MetricsRange.month => 30,
  };
  final buckets = granularity == MetricsGranularity.hour
      ? [
          for (var h = 0; h < 24; h++)
            (h < 8 || h > 21) ? 0 : (((seed + h * 13) % 9) + (h >= 10 && h <= 13 ? 4 : 0) + (h >= 17 && h <= 20 ? 3 : 0)) * days ~/ (days > 1 ? 2 : 1),
        ]
      : [for (var d = 0; d < days; d++) ((seed + d * 7) % 23) + 5];
  final messages = buckets.fold<int>(0, (s, b) => s + b);
  return StaffMetrics(
    name: name,
    messages: messages,
    conversations: (messages / 3.2).round(),
    avgResponseSec: 90 + seed % 420,
    buckets: buckets,
  );
}
