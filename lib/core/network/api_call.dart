import '../error/app_exception.dart';

/// Texto para mostrar de un error de la API (el backend ya lo manda en
/// español) o uno genérico.
String apiErrorText(Object e) => e is AppException ? e.message : 'Ocurrió un error inesperado';

/// Ejecuta [call] y devuelve el error para mostrar, o null si salió bien.
/// Es la forma de los métodos de los notifiers: `Future<String?>`.
Future<String?> apiTry(Future<void> Function() call) async {
  try {
    await call();
    return null;
  } catch (e) {
    return apiErrorText(e);
  }
}
