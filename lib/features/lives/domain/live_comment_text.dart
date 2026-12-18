import 'package:flutter/widgets.dart';

String normalizeLiveComment(String input) {
  final line = input.replaceAll(RegExp(r'\r\n|[\r\n\u0085\u2028\u2029]'), ' ').trim();
  // Preserve symbol and emoji counts for server moderation.
  return line.replaceAllMapped(
    RegExp(r'([\p{L}\p{N} .,!?¿¡])\1{6,}', unicode: true),
    (match) => match[1]! * 3,
  );
}

bool validLiveCommentLength(String text) =>
    text.isNotEmpty && text.characters.length <= 200;
