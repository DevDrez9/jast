import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../../core/auth/auth_state.dart';

bool get canReceiveSharedVideos =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

class SharedVideo {
  SharedVideo(this.path);

  final String path;
  final _sheetClosed = Completer<void>();
  Future<void> get sheetClosed => _sheetClosed.future;
  Future<void>? submission;
  bool _sheetOpened = false;

  bool claimSheet() {
    if (_sheetOpened || _sheetClosed.isCompleted) return false;
    _sheetOpened = true;
    return true;
  }

  void closeSheet() {
    if (!_sheetClosed.isCompleted) _sheetClosed.complete();
  }

  Future<void> deleteCopy() async {
    try {
      await File(path).delete();
    } on FileSystemException {
      // El archivo puede haberse borrado al aceptar la subida o purgar la caché.
    }
  }
}

class SharedVideoService {
  SharedVideoService({
    required this.auth,
    required this.hasStore,
    required this.isReady,
    required this.login,
    required this.showNoStore,
    required this.openUpload,
  });

  static const _channel = MethodChannel('jast/shared_video');

  final AuthState Function() auth;
  final bool Function(AuthAuthenticated) hasStore;
  final bool Function() isReady;
  final VoidCallback login;
  final VoidCallback showNoStore;
  final Future<void> Function(SharedVideo) openUpload;

  final _seen = <String>{};
  SharedVideo? _pending;
  bool _started = false;
  bool _disposed = false;
  bool _busy = false;
  bool _loginRequested = false;

  Future<void> start() async {
    if (!canReceiveSharedVideos || _started || _disposed) return;
    _started = true;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'received') _receive(call.arguments);
    });
    try {
      _receive(await _channel.invokeMethod<String>('takeInitial'));
    } on MissingPluginException {
      // No hay un Activity conectado en los tests sin canal simulado.
    }
  }

  void _receive(Object? path) {
    if (path is! String || path.isEmpty || !_seen.add(path)) return;
    final video = SharedVideo(path);
    if (_disposed) {
      unawaited(video.deleteCopy());
      return;
    }
    unawaited(_pending?.deleteCopy());
    _pending = video;
    resume();
  }

  void resume() {
    if (_disposed || _busy || _pending == null || !isReady()) return;
    final state = auth();
    if (state is AuthInitial ||
        state is AuthLoading ||
        state is AuthTwoFactorRequired) {
      return;
    }
    if (state is! AuthAuthenticated) {
      if (!_loginRequested) {
        _loginRequested = true;
        login();
      }
      return;
    }
    _loginRequested = false;
    _busy = true;
    unawaited(_handle(state, _pending!));
  }

  void cancelLogin() {
    if (!_loginRequested || auth() is AuthAuthenticated) return;
    _loginRequested = false;
    unawaited(_pending?.deleteCopy());
    _pending = null;
  }

  Future<void> _handle(AuthAuthenticated state, SharedVideo video) async {
    _pending = null;
    try {
      if (hasStore(state)) {
        await openUpload(video);
      } else {
        showNoStore();
      }
    } finally {
      try {
        // Cerrar la hoja no interrumpe una subida que el usuario confirmó.
        await video.submission;
      } finally {
        await video.deleteCopy();
        _busy = false;
        resume();
      }
    }
  }

  void dispose() {
    _disposed = true;
    if (_started) _channel.setMethodCallHandler(null);
    unawaited(_pending?.deleteCopy());
    _pending = null;
  }
}
