import 'package:flutter/foundation.dart';

import '../data/video_models.dart';

class StoreVideoPagination extends ChangeNotifier {
  StoreVideoPagination(this._fetch, {this.businessId});

  final Future<VideoPage<StoreVideo>> Function(String? cursor) _fetch;
  final String? businessId;
  final _items = <String, StoreVideo>{};
  final _seenCursors = <String>{};
  String? _cursor;
  bool _hasMore = true;
  bool _loading = false;
  bool _disposed = false;
  Object? _error;

  List<StoreVideo> get items => List.unmodifiable(_items.values);
  bool get hasMore => _hasMore;
  bool get loading => _loading;
  Object? get error => _error;

  Future<void> loadNext() async {
    if (_loading || !_hasMore || _disposed) return;
    _loading = true;
    _error = null;
    notifyListeners();

    final previousCount = _items.length;
    try {
      // A business can have no matches on a page even when later pages do.
      do {
        final page = await _fetch(_cursor);
        if (_disposed) return;
        for (final video in page.items) {
          if (businessId == null || video.business?.id == businessId) {
            _items.putIfAbsent(video.id, () => video);
          }
        }
        final next = page.nextCursor;
        _hasMore = next != null && next.isNotEmpty && _seenCursors.add(next);
        _cursor = next;
      } while (_hasMore && _items.length == previousCount);
    } catch (error) {
      _error = error;
    } finally {
      _loading = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
