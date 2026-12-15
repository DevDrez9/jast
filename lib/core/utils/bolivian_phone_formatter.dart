import 'dart:math' as math;

import 'package:flutter/services.dart';

class BolivianPhoneFormatter extends TextInputFormatter {
  const BolivianPhoneFormatter();

  static const _localLength = 8;
  // Ningún celular boliviano empieza en 591 ni en 00 (empiezan en 6 o 7).
  static final _countryPrefix = RegExp(r'^(?:00)?591');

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
