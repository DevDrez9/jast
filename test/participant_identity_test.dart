import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/core/auth/auth_state.dart';
import 'package:jota_store/core/constants/app_enums.dart';
import 'package:jota_store/core/network/dto/dto.dart';
import 'package:jota_store/core/network/mappers/social_dto_mappers.dart';
import 'package:jota_store/features/lives/domain/live_comment_identity.dart';

void main() {
  const personalPhoto = 'https://example.invalid/rosario.jpg';
  const storeLogo = 'https://example.invalid/illimani.png';
  final seller = AuthAuthenticated(
    roles: ['BUYER', 'SELLER'],
    activeRole: AppRole.seller,
    name: 'Rosario Mamani',
    profilePictureUrl: personalPhoto,
  );
  const store = LiveStoreDto(
    id: 'illimani',
    storeName: 'Librería Illimani',
    logoUrl: storeLogo,
  );

  group('Identidad del comentario de live', () {
    test('el anfitrión comenta con el nombre y el logo de su tienda', () {
      expect(
        liveCommentIdentity(user: seller, hostStore: store, isHost: true),
        (name: 'Librería Illimani', avatarUrl: storeLogo),
      );
    });

    test('el espectador comenta con su perfil personal en ambos modos', () {
      for (final role in [AppRole.buyer, AppRole.seller]) {
        expect(
          liveCommentIdentity(
            user: seller.copyWith(activeRole: role),
            hostStore: store,
            isHost: false,
          ),
          (name: 'Rosario Mamani', avatarUrl: personalPhoto),
        );
      }
    });

    test('un anfitrión sin logo conserva el avatar vacío', () {
      expect(
        liveCommentIdentity(
          user: seller,
          hostStore: const LiveStoreDto(id: 'illimani', storeName: 'Librería Illimani'),
          isHost: true,
        ),
        (name: 'Librería Illimani', avatarUrl: null),
      );
    });

    test('un espectador sin foto conserva el avatar vacío', () {
      final user = AuthAuthenticated(roles: ['BUYER'], name: 'Rosario Mamani');
      expect(
        liveCommentIdentity(user: user, hostStore: store, isHost: false),
        (name: 'Rosario Mamani', avatarUrl: null),
      );
    });
  });

  test('el chat muestra la identidad de la contraparte según el rol de la sesión', () {
    final session = {
      'id': 'chat-illimani',
      'buyerId': 'rosario-buyer',
      'sellerId': 'illimani',
      'buyer': {
        'userId': 'rosario',
        'user': {'displayName': 'Rosario Mamani', 'profilePictureUrl': personalPhoto},
      },
      'seller': {
        'id': 'illimani',
        'userId': 'owner',
        'storeName': 'Librería Illimani',
        'logoUrl': storeLogo,
      },
    };
    final buyerChat = ChatSessionListItemDto.fromJson({
      ...session,
      'myRole': 'buyer',
    }).toDomain(myUserId: 'rosario');
    final sellerChat = ChatSessionListItemDto.fromJson({
      ...session,
      'myRole': 'seller',
    }).toDomain(myUserId: 'owner');

    expect(buyerChat.counterpartName, 'Librería Illimani');
    expect(buyerChat.counterpartAvatarUrl, storeLogo);
    expect(sellerChat.counterpartName, 'Rosario Mamani');
    expect(sellerChat.counterpartAvatarUrl, personalPhoto);
  });
}
