import 'package:flutter/foundation.dart';

/// Reinicio en caliente de la app: `main.dart` arma el `ProviderScope` con
/// la clave [generation]. Al incrementarla se descarta el contenedor de
/// Riverpod completo (todos los providers, el router y la sesión en
/// memoria) y se crea uno nuevo, que lee de nuevo `AppEnv`.
///
/// Se usa al cambiar el modo demo o el servidor, y al cerrar sesión con la
/// API (para que no quede nada del usuario anterior).
class AppRestart {
  static final ValueNotifier<int> generation = ValueNotifier<int>(0);

  static void restart() => generation.value++;
}
