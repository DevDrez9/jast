import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/storage/storage_provider.dart';

typedef LiveViewerPrefs = ({bool commentsOpen, bool panelOpen});

final liveViewerPrefsProvider =
    NotifierProvider<LiveViewerPrefsNotifier, LiveViewerPrefs>(
      LiveViewerPrefsNotifier.new,
    );

class LiveViewerPrefsNotifier extends Notifier<LiveViewerPrefs> {
  LiveViewerPrefsNotifier({
    Future<SharedPreferences> Function() loadStorage =
        SharedPreferences.getInstance,
  }) : _loadStorage = loadStorage;

  final Future<SharedPreferences> Function() _loadStorage;

  static const _commentsKey = 'live_viewer_comments_open';
  static const _panelKey = 'live_viewer_panel_open';
  static const _defaults = (commentsOpen: true, panelOpen: false);
  final _edited = <String>{};
  late Future<SharedPreferences?> _storage;

  @override
  LiveViewerPrefs build() {
    try {
      final prefs = ref.read(sharedPreferencesProvider);
      _storage = Future.value(prefs);
      return _restore(prefs, _defaults);
    } catch (_) {
      // Los entornos sin el override de main pueden cargar el plugin después.
      _storage = _load();
      return _defaults;
    }
  }

  Future<SharedPreferences?> _load() async {
    try {
      final prefs = await _loadStorage();
      if (ref.mounted) state = _restore(prefs, state);
      return prefs;
    } catch (_) {
      return null;
    }
  }

  LiveViewerPrefs _restore(SharedPreferences prefs, LiveViewerPrefs current) {
    bool read(String key, bool fallback) {
      final saved = prefs.get(key);
      return !_edited.contains(key) && saved is bool ? saved : fallback;
    }

    return (
      commentsOpen: read(_commentsKey, current.commentsOpen),
      panelOpen: read(_panelKey, current.panelOpen),
    );
  }

  void setCommentsOpen(bool open) {
    _edited.add(_commentsKey);
    state = (commentsOpen: open, panelOpen: state.panelOpen);
    unawaited(_save((prefs) => prefs.setBool(_commentsKey, open)));
  }

  void setPanelOpen(bool open) {
    _edited.add(_panelKey);
    state = (commentsOpen: state.commentsOpen, panelOpen: open);
    unawaited(_save((prefs) => prefs.setBool(_panelKey, open)));
  }

  Future<void> _save(Future<bool> Function(SharedPreferences) write) async {
    try {
      final prefs = await _storage;
      if (prefs != null) await write(prefs);
    } catch (_) {
      // La preferencia sigue vigente en memoria.
    }
  }
}
