import 'dart:async';

import '../domain/live_room_event.dart';

/// One trailing update per window, even under continuous socket traffic.
class LiveViewerBatch {
  LiveViewerBatch(this.publish);
  final void Function(int?, int?, List<LiveComment>?) publish;
  Timer? _timer;
  int? _likes, _views;
  Map<String, LiveComment>? _comments;

  bool add(LiveRoomEvent event, List<LiveComment> current) {
    switch (event) {
      case LiveLikes():
        _likes = event.likesCount;
      case LiveViewers():
        _views = event.viewerCount;
      case LiveCommentAdded():
        final comments = _comments ??= {for (final c in current) c.id: c};
        final comment = event.comment;
        comments.remove(comment.id);
        comments[comment.id] = comment;
        if (comments.length > 50) comments.remove(comments.keys.first);
      default:
        return false;
    }
    _timer ??= Timer(const Duration(milliseconds: 225), _flush);
    return true;
  }

  bool hasComment(String id) => _comments?.containsKey(id) ?? false;

  void remove(String id) => _comments?.remove(id);

  void _flush() {
    final likes = _likes;
    final views = _views;
    final comments = _comments?.values.toList();
    clear();
    publish(likes, views, comments);
  }

  void clear() {
    _timer?.cancel();
    _timer = null;
    _likes = _views = null;
    _comments = null;
  }
}
