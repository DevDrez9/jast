import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/core/utils/bolivian_phone_formatter.dart';
import 'package:jota_store/core/utils/formatters.dart';

void main() {
  const formatter = BolivianPhoneFormatter();

  test('normalizes and displays a mobile number starting with 5', () {
    expect(normalizeBoPhone('51234567'), '+59151234567');
    expect(formatBoPhone('51234567'), '+591 5123 4567');
    expect(formatPhonesIn('Tel. +59151234567'), 'Tel. +591 5123 4567');
  });

  for (final phone in ['51234567', '59123456']) {
    test('preserves local digits while typing $phone', () {
      var value = TextEditingValue.empty;
      for (final digit in phone.split('')) {
        final text = value.text + digit;
        value = formatter.formatEditUpdate(
          value,
          TextEditingValue(
            text: text,
            selection: TextSelection.collapsed(offset: text.length),
          ),
        );
      }
      expect(value.text, phone);
    });
  }

  for (final input in [
    '69999001',
    '+59169999001',
    '591 69999001',
    '0059169999001',
    '+591 6999-9001',
  ]) {
    test('normalizes $input to the local number', () {
      final result = formatter.formatEditUpdate(
        TextEditingValue.empty,
        TextEditingValue(
          text: input,
          selection: TextSelection.collapsed(offset: input.length),
        ),
      );

      expect(result.text, '69999001');
      expect(result.selection, const TextSelection.collapsed(offset: 8));
    });
  }

  test('accepts a local number one digit at a time', () {
    const phone = '70123456';
    var value = TextEditingValue.empty;
    for (var length = 1; length <= phone.length; length++) {
      final edit = TextEditingValue(
        text: phone.substring(0, length),
        selection: TextSelection.collapsed(offset: length),
      );
      value = formatter.formatEditUpdate(value, edit);
      expect(value, edit);
    }
  });

  test('truncates long input and keeps both selection offsets in range', () {
    final result = formatter.formatEditUpdate(
      TextEditingValue.empty,
      const TextEditingValue(
        text: '69999001234',
        selection: TextSelection(baseOffset: 10, extentOffset: 3),
      ),
    );

    expect(result.text, '69999001');
    expect(
      result.selection,
      const TextSelection(baseOffset: 8, extentOffset: 3),
    );
  });

  for (final typed in ['59169999001', '0059169999001', '+59169999001']) {
    test('drops the country code when typing $typed digit by digit', () {
      var value = TextEditingValue.empty;
      for (final char in typed.split('')) {
        final text = value.text + char;
        value = formatter.formatEditUpdate(
          value,
          TextEditingValue(
            text: text,
            selection: TextSelection.collapsed(offset: text.length),
          ),
        );
      }
      expect(value.text, '69999001');
      expect(value.selection, const TextSelection.collapsed(offset: 8));
    });
  }

  test('keeps the cursor near an edit in the middle', () {
    final result = formatter.formatEditUpdate(
      const TextEditingValue(text: '69999001'),
      const TextEditingValue(
        text: '698-99001',
        selection: TextSelection.collapsed(offset: 4),
      ),
    );

    expect(result.text, '69899001');
    expect(result.selection, const TextSelection.collapsed(offset: 3));
  });
}
