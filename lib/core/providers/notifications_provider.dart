import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../../features/notifications/domain/models/notification_model.dart';
import '../auth/auth_provider.dart';
import '../config/app_env.dart';
import '../network/api/notifications_api.dart';
import '../network/api_call.dart';
import '../network/mappers/social_dto_mappers.dart';

/// Notificaciones in-app. Demo: semillas + las que generan los providers.
/// API: `GET /notifications/history` (se refresca cada minuto: el backend no
/// las manda por socket), `PATCH /notifications/:id/read` y
/// `PATCH /notifications/read-all`.
class NotificationsNotifier extends StateNotifier<List<NotificationModel>> {
  NotificationsNotifier(this._ref, {bool loggedIn = false})
    : super(AppEnv.useMock ? mockNotifications : const []) {
    if (AppEnv.useApi && loggedIn) {
      load();
      _poll = Timer.periodic(const Duration(seconds: 60), (_) => load());
    }
  }

  final Ref _ref;
  Timer? _poll;

  NotificationsApi get _api => _ref.read(notificationsApiProvider);

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  /// GET /notifications/history (las 50 más recientes, leídas y sin leer).
  Future<void> load() async {
    if (AppEnv.useMock) return;
    try {
      final page = await _api.getHistory(page: 1, limit: 50);
      if (!mounted) return;
      state = [for (final n in page.items) n.toDomain()]
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    } catch (_) {}
  }

  void markAsRead(String id) {
    if (AppEnv.useApi) apiTry(() => _api.markAsRead(id));
    state = state.map((notif) {
      if (notif.id == id) {
        // En un caso real haríamos copyWith, pero NotificationModel no lo tiene, así que lo recreamos
        return NotificationModel(
          id: notif.id,
          title: notif.title,
          body: notif.body,
          category: notif.category,
          type: notif.type,
          createdAt: notif.createdAt,
          isRead: true,
          extraInfo: notif.extraInfo,
          buttonText: notif.buttonText,
          link: notif.link,
        );
      }
      return notif;
    }).toList();
  }

  void markAllAsRead() {
    if (AppEnv.useApi) apiTry(() => _api.markAllAsRead());
    state = state
        .map(
          (notif) => NotificationModel(
            id: notif.id,
            title: notif.title,
            body: notif.body,
            category: notif.category,
            type: notif.type,
            createdAt: notif.createdAt,
            isRead: true,
            extraInfo: notif.extraInfo,
            buttonText: notif.buttonText,
            link: notif.link,
          ),
        )
        .toList();
  }

  /// Agrega una notificación nueva arriba (mock de push del backend).
  void push(NotificationModel notification) {
    // Con la API las notificaciones las crea el backend: solo se refresca.
    if (AppEnv.useApi) {
      load();
      return;
    }
    state = [notification, ...state];
  }

  /// Atajo para las notificaciones que genera el backend en los momentos
  /// clave (`type` ORDER, PAYMENT, SYSTEM, CHAT + `link`).
  void notify(
    String title,
    String body, {
    NotificationType type = NotificationType.logistics,
    String category = 'Pedidos',
    String? link,
  }) {
    push(
      NotificationModel(
        id: 'n-${DateTime.now().microsecondsSinceEpoch}',
        title: title,
        body: body,
        category: category,
        type: type,
        createdAt: DateTime.now(),
        link: link,
      ),
    );
  }

  int get unreadCount => state.where((notif) => !notif.isRead).length;
}

final notificationsProvider =
    StateNotifierProvider<NotificationsNotifier, List<NotificationModel>>((
      ref,
    ) {
      final scope = ref.watch(sessionScopeProvider);
      return NotificationsNotifier(ref, loggedIn: scope != null);
    });

/// Cantidad de notificaciones sin leer (reactivo).
final unreadNotificationsProvider = Provider<int>((ref) {
  return ref.watch(notificationsProvider).where((n) => !n.isRead).length;
});
