import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class LiveImmersive {
  static const _systemBars = MethodChannel(
    'devdrez.jota_store/live_system_bars',
  );
  static Future<void> _chrome = Future.value();
  bool _immersive = false;

  Future<void> set(bool immersive) {
    if (_immersive == immersive) return _chrome;
    _immersive = immersive;
    return _chrome = _chrome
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
  }
}
