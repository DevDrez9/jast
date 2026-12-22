import '../../../core/error/app_exception.dart';
import '../../../core/widgets/error_state.dart';

int? videoDaysRemaining(DateTime? expiresAt, DateTime now) {
  if (expiresAt == null) return null;
  final remaining = expiresAt.difference(now);
  if (remaining <= Duration.zero) return 0;
  const day = Duration.microsecondsPerDay;
  return (remaining.inMicroseconds + day - 1) ~/ day;
}

String videoErrorMessage(Object error) {
  if (error is! AppException)
    return 'Ocurrió un error con el video. Inténtalo de nuevo.';
  return switch ((error.statusCode, error.code)) {
    (409, 'VIDEO_LIMIT') =>
      'Ya tienes diez videos activos. Borra uno para subir otro.',
    (429, _) => ErrorState.throttledMessage,
    (503, _) => 'Los videos no están disponibles ahora.',
    _ => error.message,
  };
}
