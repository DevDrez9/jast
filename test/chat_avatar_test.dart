import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/core/constants/app_enums.dart';
import 'package:jota_store/core/widgets/app_network_image.dart';
import 'package:jota_store/features/chat/chat_screen.dart';
import 'package:jota_store/features/chat/domain/models/chat_session_model.dart';

void main() {
  testWidgets('chat list shows the participant image or initial', (tester) async {
    Widget tile(String? url) => ChatTile(
          chat: ChatSessionModel(
            id: 'chat',
            counterpartName: 'Tienda',
            counterpartAvatarUrl: url,
            productTitle: 'Camisa',
            lastMessage: 'Hola',
            lastMessageAt: DateTime.now(),
            unread: 0,
            stage: ChatStage.values.first,
          ),
        );

    const photo = 'https://example.org/logo.png';
    await tester.pumpWidget(ProviderScope(child: MaterialApp(
      home: Scaffold(body: ListView(children: [tile(photo), tile(null)])),
    )));
    expect(tester.widget<AppNetworkImage>(find.byType(AppNetworkImage)).url, photo);
    expect(find.text('T'), findsOneWidget);
  });
}
