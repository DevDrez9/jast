import '../../../core/error/app_exception.dart';
import '../../../core/widgets/error_state.dart';

String videoDurationLabel(int seconds) {
  if (seconds % 60 != 0 || seconds < 60) return '$seconds segundos';
  final minutes = seconds ~/ 60;
  return minutes == 1 ? '1 minuto' : '$minutes minutos';
}

String videoTimeLabel(int milliseconds) {
  final seconds = milliseconds ~/ 1000;
  return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
}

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
    (409, 'VIDEO_LIMIT') when error.message.trim().isEmpty =>
      'Llegaste al límite de videos activos. Borra uno para subir otro.',
    (429, _) => ErrorState.throttledMessage,
    (503, _) => 'Los videos no están disponibles ahora.',
    _ => error.message,
  };
}
