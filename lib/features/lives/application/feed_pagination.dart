import 'package:flutter/foundation.dart';

import '../../../core/error/app_exception.dart';
import '../data/feed_models.dart';

typedef FetchFeedPage = Future<FeedPage> Function(FeedTab tab, String? cursor);

class FeedPagination extends ChangeNotifier {
  FeedPagination(this.tab, this._fetch);

  final FeedTab tab;
  final FetchFeedPage _fetch;
  final _items = <String, FeedItem>{};
  final _seenCursors = <String>{};
  String? _cursor;
  bool _disposed = false;
  bool _loading = false;
  bool _hasMore = true;
  bool _legacy = false;
  Object? _error;
  int _generation = 0;

  List<FeedItem> get items => List.unmodifiable(_items.values);
  bool get loading => _loading;
  bool get hasMore => _hasMore;
  bool get legacy => _legacy;
  Object? get error => _error;
  int get generation => _generation;

  void _reset() {
    _generation++;
    _items.clear();
    _seenCursors.clear();
    _cursor = null;
    _hasMore = true;
  }

  Future<void> refresh() async {
    if (_loading || _disposed || _legacy) return;
    _reset();
    await loadNext();
  }

  Future<void> loadNext() async {
    if (_loading || !_hasMore || _disposed || _legacy) return;
    _loading = true;
    _error = null;
    notifyListeners();
    var previousCount = _items.length;
    var restarted = false;
    try {
      do {
        final cursor = _cursor;
        FeedPage page;
        try {
          page = await _fetch(tab, cursor);
        } on AppException catch (error) {
          if (_disposed) return;
          if (error.statusCode != 400 || cursor == null || restarted) rethrow;
          restarted = true;
          _reset();
          previousCount = 0;
          page = await _fetch(tab, null);
        }
        if (_disposed) return;
        for (final item in page.items) {
          _items.putIfAbsent(item.key, () => item);
        }
        final next = page.nextCursor;
        _hasMore = next != null && _seenCursors.add(next);
        _cursor = next;
      } while (_hasMore && _items.length == previousCount);
    } catch (error) {
      if (error is AppException && error.statusCode == 404) {
        _reset();
        _legacy = true;
        _hasMore = false;
      } else {
        _error = error;
      }
    } finally {
      _loading = false;
      if (!_disposed) notifyListeners();
    }
  }

  /// Con la lista agotada, añade al final lo publicado desde entonces sin mover
  /// lo que ya se ve. Un fallo aquí se ignora: se reintenta en la siguiente ronda.
  Future<void> pollLatest() async {
    if (_loading || _hasMore || _disposed || _legacy) return;
    _loading = true;
    final generation = _generation;
    try {
      final page = await _fetch(tab, null);
      if (_disposed || generation != _generation) return;
      final before = _items.length;
      for (final item in page.items) {
        _items.putIfAbsent(item.key, () => item);
      }
      if (_items.length > before) notifyListeners();
    } catch (_) {
    } finally {
      _loading = false;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
