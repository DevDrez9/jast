import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/features/lives/domain/live_comment_text.dart';
import 'package:jota_store/features/lives/domain/live_room_event.dart';
import 'package:jota_store/features/lives/presentation/seller/live_host_chat.dart';
import 'package:jota_store/features/lives/presentation/widgets/live_chat.dart';

void main() {
  test('normaliza líneas y repeticiones sin ocultar emojis', () {
    expect(normalizeLiveComment(' holaaaaaaaa\r\nsí '), 'holaaa sí');
    expect(normalizeLiveComment('aaaaaa'), 'aaaaaa');
    expect(normalizeLiveComment('👍🏽' * 11), '👍🏽' * 11);
    expect(validLiveCommentLength('a' * 199 + '👍🏽'), isTrue);
    expect(validLiveCommentLength('a' * 201), isFalse);
  });

  for (final host in [false, true]) {
    for (final pinned in [false, true]) {
      testWidgets('200 caracteres completos host=$host anclado=$pinned', (tester) async {
        final LiveComment comment = (
          id: '1', userId: 'u', name: 'Ana', avatarUrl: null,
          isSeller: false, sellerId: null, replyTo: null,
          text: 'abcde' * 40, at: null,
        );
        final pin = pinned ? comment : null;
        await tester.pumpWidget(MaterialApp(home: Scaffold(body: SizedBox(
          width: 270,
          child: host
              ? LiveHostChat(comments: [comment], pinned: pin, canComment: true,
                  send: (_) async => true, moderate: (_) {})
              : LiveComments([comment], pinned: pin),
        ))));
        final bubble = find.byWidgetPredicate((w) =>
            w is RichText && w.text.toPlainText().endsWith(comment.text));
        final text = tester.widget<RichText>(bubble);
        expect(text.maxLines, isNull);
        expect(text.overflow, isNot(TextOverflow.ellipsis));
        expect(text.softWrap, isTrue);
        expect(tester.getSize(bubble).height, greaterThan(60));
        expect(tester.takeException(), isNull);
      });
    }
  }
}
