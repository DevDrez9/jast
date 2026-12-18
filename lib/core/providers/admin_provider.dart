import '../network/api/sanctions_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../config/app_env.dart';
import '../constants/app_enums.dart';
import '../mock/mock_seeds.dart';
import '../network/api/admin_api.dart';
import '../network/api_call.dart';
import '../network/dto/dto.dart';
import '../network/mappers/people.dart';
import '../network/mappers/social_dto_mappers.dart';

/// Usuario visto desde el panel de administración.
class AdminUser {
  final String id;
  final String name;
  final String contact;
  final List<String> roles;
  final AccountStatus status;
  final int strikes;
  final DateTime? suspendedUntil;
  final KycStatus kycStatus;

  /// Solo en la cola de KYC (API): foto del carnet y número de CI.
  final String? kycPhotoUrl;
  final String? kycCiNumber;

  /// Tienda del usuario (`sellerProfile { id, storeName }`), si vende.
  final String? sellerId;
  final String? storeName;

  /// Celular (`+591…`): para buscar por celular en el panel.
  final String phone;

  const AdminUser({
    required this.id,
    required this.name,
    required this.contact,
    required this.roles,
    this.status = AccountStatus.active,
    this.strikes = 0,
    this.suspendedUntil,
    this.kycStatus = KycStatus.unverified,
    this.kycPhotoUrl,
    this.kycCiNumber,
    this.sellerId,
    this.storeName,
    this.phone = '',
  });

  bool get isBanned => status == AccountStatus.banned;

  AdminUser copyWith({AccountStatus? status, DateTime? suspendedUntil, int? strikes, KycStatus? kycStatus, List<String>? roles}) => AdminUser(
        id: id,
        name: name,
        contact: contact,
        roles: roles ?? this.roles,
        status: status ?? this.status,
        strikes: strikes ?? this.strikes,
        suspendedUntil: status == null ? suspendedUntil ?? this.suspendedUntil : suspendedUntil,
        kycStatus: kycStatus ?? this.kycStatus,
        kycPhotoUrl: kycPhotoUrl,
        kycCiNumber: kycCiNumber,
        sellerId: sellerId,
        storeName: storeName,
        phone: phone,
      );
}

class AdminUsersNotifier extends StateNotifier<List<AdminUser>> {
  AdminUsersNotifier(this._ref) : super(AppEnv.useMock ? MockSeeds.adminUsers() : const []);

  final Ref _ref;

  AdminApi get _api => _ref.read(adminApiProvider);

  static const _pageSize = 100;
  int _offset = 0;
  bool _hasMore = false;

  /// Quedan usuarios por pedir (API).
  bool get hasMore => AppEnv.useApi && _hasMore;

  /// GET /admin/users?limit=&offset=0.
  Future<void> load() async {
    if (AppEnv.useMock) return;
    try {
      final list = [for (final u in await _api.getUsers(limit: _pageSize, offset: 0)) u.toDomain()];
      _offset = list.length;
      _hasMore = list.length == _pageSize;
      if (mounted) state = list;
    } catch (_) {}
  }

  /// GET /admin/users?offset= (los ya cargados).
  Future<void> loadMore() async {
    if (!hasMore) return;
    try {
      final list = [for (final u in await _api.getUsers(limit: _pageSize, offset: _offset)) u.toDomain()];
      _offset += list.length;
      _hasMore = list.length == _pageSize;
      final known = {for (final u in state) u.id};
      if (mounted) state = [...state, for (final u in list) if (!known.contains(u.id)) u];
    } catch (_) {}
  }

  /// PATCH /admin/users/:userId/status { status }: banear o reactivar. Con
  /// la API corta el acceso al instante (el backend revalida en cada request).
  Future<String?> setStatus(String id, bool banned, {bool resetStrikes = false}) async {
    if (AppEnv.useApi) {
      final error = await apiTry(() => _ref.read(sanctionsApiProvider).status(id, banned, resetStrikes));
      if (error == null) await load();
      return error;
    }
    setBanned(id, banned);
    if (!banned && resetStrikes) await this.resetStrikes(id);
    return null;
  }

  Future<String?> suspend(String id, int? days) async {
    if (AppEnv.useApi) {
      final error = await apiTry(() => _ref.read(sanctionsApiProvider).suspend(id, days));
      if (error == null) await load();
      return error;
    }
    _update(id, (u) => u.copyWith(
      status: AccountStatus.suspended,
      suspendedUntil: days == null ? null : DateTime.now().add(Duration(days: days)),
    ));
    return null;
  }

  /// PATCH /admin/users/:userId/strikes/reset.
  Future<String?> resetStrikes(String id) async {
    if (AppEnv.useApi) {
      final error = await apiTry(() => _api.resetUserStrikes(id));
      if (error == null) await load();
      return error;
    }
    _update(id, (u) => u.copyWith(strikes: 0));
    return null;
  }

  void _update(String id, AdminUser Function(AdminUser) change) {
    state = [for (final u in state) u.id == id ? change(u) : u];
  }

  /// Un baneo corta el acceso al instante (el backend revalida en cada request).
  void setBanned(String id, bool banned) =>
      _update(id, (u) => u.copyWith(status: banned ? AccountStatus.banned : AccountStatus.active));

  void addStrike(String id) => _update(id, (u) {
        final strikes = u.strikes + 1;
        return u.copyWith(strikes: strikes, status: strikes >= 3 ? AccountStatus.banned : u.status);
      });

  void setKyc(String id, KycStatus status) => _update(id, (u) => u.copyWith(kycStatus: status));

  void ensureUser(AdminUser user) {
    if (state.any((u) => u.id == user.id)) return;
    state = [...state, user];
  }
}

final adminUsersProvider = StateNotifierProvider<AdminUsersNotifier, List<AdminUser>>((ref) => AdminUsersNotifier(ref));

/// Panel de usuarios al abrirse (API: GET /admin/users).
final adminUsersLoaderProvider = FutureProvider.autoDispose<void>((ref) => ref.read(adminUsersProvider.notifier).load());

/// `GET /admin/kyc-pending`: tiendas con el carnet por revisar. Cada ítem es
/// un [AdminUser] cuyo `id` es el **sellerId** (para `PATCH /admin/kyc/:sellerId`).
final kycPendingProvider = FutureProvider.autoDispose<List<AdminUser>>((ref) async {
  if (AppEnv.useMock) return const [];
  final list = await ref.read(adminApiProvider).getPendingKyc(limit: 100, offset: 0);
  return [
    for (final k in list)
      AdminUser(
        id: k.id,
        name: k.storeName,
        contact: k.user.email,
        roles: const ['SELLER'],
        kycStatus: k.kycStatus,
        kycPhotoUrl: k.kycPhotoUrl,
        kycCiNumber: k.kycCiNumber,
      ),
  ];
});

/// PATCH /admin/kyc/:sellerId { status } (APPROVED / REJECTED).
Future<String?> resolveKyc(WidgetRef ref, String sellerId, KycStatus status) async {
  if (AppEnv.useMock) {
    ref.read(adminUsersProvider.notifier).setKyc(sellerId, status);
    return null;
  }
  final error = await apiTry(() => ref.read(adminApiProvider).updateKycStatus(sellerId, AdminKycStatusBody(status: status)));
  ref.invalidate(kycPendingProvider);
  return error;
}

/// `GET /admin/audit-logs` (los 100 últimos).
final auditLogsProvider = FutureProvider.autoDispose<List<AuditLogEntity>>((ref) async {
  if (AppEnv.useMock) return const [];
  return ref.read(adminApiProvider).getAuditLogs(limit: 100, offset: 0);
});

/// Nombre corto para mostrar quién hizo un cambio en la auditoría.
/// Quién hizo el cambio. `changedBy` es el id del usuario (UUID): se busca
/// en [names] (usuarios ya cargados) y si no está, `Usuario #2C418978`.
/// Antes el UUID pasaba por el formateador de nombres («2c418978 E8a8 …»).
String auditActor(String? changedBy, [Map<String, String> names = const {}]) {
  if (changedBy == null || changedBy.isEmpty) return 'Sistema';
  final known = names[changedBy];
  if (known != null && known.isNotEmpty) return known;
  if (RegExp(r'^[0-9a-fA-F]{8}-').hasMatch(changedBy)) return 'Usuario #${changedBy.substring(0, 8).toUpperCase()}';
  return displayNameFromEmail(changedBy, fallback: changedBy);
}

/// Cola de KYC en revisión manual (el OCR no pudo decidir).
final kycQueueProvider = Provider<List<AdminUser>>((ref) {
  if (AppEnv.useApi) return ref.watch(kycPendingProvider).value ?? const [];
  return ref
      .watch(adminUsersProvider)
      .where((u) => u.kycStatus == KycStatus.manualReview || u.kycStatus == KycStatus.pending)
      .toList();
});

/// Muestra las herramientas internas (admin, repartidor, encargado, soporte)
/// y los botones «Simular…» aunque el usuario no tenga esos roles. Solo para
/// la fase de pruebas.
final testToolsEnabledProvider = StateProvider<bool>((ref) => AppEnv.useMock);
