import 'live_room_event.dart';

abstract interface class LiveRoomClient {
  Stream<LiveRoomEvent> get events;
  void connect();
  Future<LiveCommentResult> sendComment(String text);
  void sendLikes(int count);
  Future<LiveCommentResult> report(String commentId, String reason);
  Future<LiveCommentResult> pinComment(String commentId);
  Future<LiveCommentResult> deleteComment(String commentId);
  void dispose();
}
