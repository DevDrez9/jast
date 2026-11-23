import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/storage/storage_provider.dart';

typedef LiveViewerPrefs = ({bool commentsOpen, bool panelOpen, bool catalog});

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
  static const _tabKey = 'live_viewer_panel_tab';
  static const LiveViewerPrefs _defaults = (
    commentsOpen: true,
    panelOpen: true,
    catalog: true,
  );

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
    final comments = prefs.get(_commentsKey);
    final panel = prefs.get(_panelKey);
    final tab = prefs.get(_tabKey);
    return (
      commentsOpen: !_edited.contains(_commentsKey) && comments is bool
          ? comments
          : current.commentsOpen,
      panelOpen: !_edited.contains(_panelKey) && panel is bool
          ? panel
          : current.panelOpen,
      catalog: !_edited.contains(_tabKey) && tab == 'gifts'
          ? false
          : current.catalog,
    );
  }

  void setCommentsOpen(bool open) {
    _edited.add(_commentsKey);
    state = (
      commentsOpen: open,
      panelOpen: state.panelOpen,
      catalog: state.catalog,
    );
    unawaited(_save((prefs) => prefs.setBool(_commentsKey, open)));
  }

  void setPanelOpen(bool open) {
    _edited.add(_panelKey);
    state = (
      commentsOpen: state.commentsOpen,
      panelOpen: open,
      catalog: state.catalog,
    );
    unawaited(_save((prefs) => prefs.setBool(_panelKey, open)));
  }

  void setCatalog(bool catalog) {
    _edited.add(_tabKey);
    state = (
      commentsOpen: state.commentsOpen,
      panelOpen: state.panelOpen,
      catalog: catalog,
    );
    unawaited(
      _save((prefs) => prefs.setString(_tabKey, catalog ? 'catalog' : 'gifts')),
    );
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
