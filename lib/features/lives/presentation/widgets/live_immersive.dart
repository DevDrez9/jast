import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class LiveImmersive {
  static const _systemBars = MethodChannel(
    'devdrez.jota_store/live_system_bars',
  );
  static Future<void>? _pendingChrome;
  bool _immersive = false;

  Future<void> set(bool immersive) {
    final pending = _pendingChrome;
    if (_immersive == immersive) return pending ?? Future<void>.value();
    _immersive = immersive;
    final transition = (pending ?? Future<void>.value())
        .then((_) async {
          await SystemChrome.setPreferredOrientations(
            immersive
                ? [
                    DeviceOrientation.landscapeLeft,
                    DeviceOrientation.landscapeRight,
                  ]
                : [DeviceOrientation.portraitUp],
          );
          await SystemChrome.setEnabledSystemUIMode(
            immersive ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
          );
          if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
            await _systemBars.invokeMethod<void>('setImmersive', immersive);
          }
        })
        .catchError((Object _) {});
    // Comparte solo el trabajo pendiente entre pantallas. Un Future ya
    // completado conserva la zona asíncrona donde se creó.
    final completion = transition.whenComplete(() {
      if (identical(_pendingChrome, transition)) _pendingChrome = null;
    });
    _pendingChrome = transition;
    return completion;
  }
}
