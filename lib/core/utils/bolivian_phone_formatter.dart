import 'dart:math' as math;

import 'package:flutter/services.dart';

class BolivianPhoneFormatter extends TextInputFormatter {
  const BolivianPhoneFormatter();

  static const _localLength = 8;
  // Los celulares empiezan en 5, 6 o 7. Un número local puede empezar en 591.
  static final _countryPrefix = RegExp(r'^(?:00591|591(?=\d{6}))');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = FilteringTextInputFormatter.digitsOnly.formatEditUpdate(
      oldValue,
      newValue,
    );
    final start = _countryPrefix.matchAsPrefix(digits.text)?.end ?? 0;
    final end = math.min(start + _localLength, digits.text.length);
    final text = digits.text.substring(start, end);

    int mapOffset(int offset) => (offset - start).clamp(0, text.length).toInt();

    final composing = digits.composing;
    return TextEditingValue(
      text: text,
      selection: digits.selection.copyWith(
        baseOffset: mapOffset(digits.selection.baseOffset),
        extentOffset: mapOffset(digits.selection.extentOffset),
      ),
      composing: composing.isValid && !composing.isCollapsed
          ? TextRange(
              start: mapOffset(composing.start),
              end: mapOffset(composing.end),
            )
          : TextRange.empty,
    );
  }
}
