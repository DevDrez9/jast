import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Libera la conexión al teclado que Android puede retener tras clearClient.
class ImeReset {
  ImeReset(FocusManager focusManager) : _focusManager = focusManager {
    _wasEditing = _isEditing;
    _focusManager.addListener(_onFocusChanged);
  }

  static const _channel = MethodChannel('devdrez.jota_store/ime');
  static ImeReset? _instance;

  static void install() {
    if (kIsWeb ||
        defaultTargetPlatform != TargetPlatform.android ||
        WidgetsBinding.instance is! WidgetsFlutterBinding) {
      return;
    }
    _instance ??= ImeReset(FocusManager.instance);
  }

  final FocusManager _focusManager;
  late bool _wasEditing;
  Timer? _pending;

  bool get _isEditing {
    final context = _focusManager.primaryFocus?.context;
    return context?.findAncestorStateOfType<EditableTextState>() != null;
  }

  void _onFocusChanged() {
    final isEditing = _isEditing;
    if (isEditing) {
      _pending?.cancel();
    } else if (_wasEditing) {
      _pending = Timer(const Duration(milliseconds: 50), _restartInput);
    }
    _wasEditing = isEditing;
  }

  Future<void> _restartInput() async {
    if (_isEditing) return;
    try {
      await _channel.invokeMethod<void>('restartInput');
    } on MissingPluginException {
      // El canal es opcional para embebidos sin la MainActivity de Android.
    }
  }

  void dispose() {
    _pending?.cancel();
    _focusManager.removeListener(_onFocusChanged);
  }
}
