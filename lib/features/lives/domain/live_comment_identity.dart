import '../../../core/auth/auth_state.dart';
import '../../../core/network/dto/lives.dart';

({String name, String? avatarUrl}) liveCommentIdentity({
  required AuthAuthenticated? user,
  required LiveStoreDto? hostStore,
  required bool isHost,
}) {
  if (isHost) {
    final name = hostStore?.storeName.trim() ?? '';
    return (name: name.isEmpty ? 'Tienda' : name, avatarUrl: hostStore?.logoUrl);
  }
  final name = user?.name.trim() ?? '';
  return (name: name.isEmpty ? 'Tú' : name, avatarUrl: user?.profilePictureUrl);
}
