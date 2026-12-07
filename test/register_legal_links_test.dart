import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/features/auth/presentation/screens/register_screen.dart';

void main() {
  testWidgets('abre los términos y la política de privacidad del registro', (
    tester,
  ) async {
    const channel = MethodChannel('plugins.flutter.io/url_launcher');
    final calls = <MethodCall>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return true;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: RegisterScreen(inModal: true)),
      ),
    );
    final terms = find.text('Términos y condiciones');
    await tester.ensureVisible(terms);
    await tester.tap(terms);
    await tester.pumpAndSettle();
    final privacy = find.text('Política de Privacidad');
    await tester.ensureVisible(privacy);
    await tester.tap(privacy);
    await tester.pumpAndSettle();
    expect(calls.map((call) => call.method), ['launch', 'launch']);
    expect(calls.map((call) => call.arguments['url']), [
      'https://buyjastsell.app/terminos',
      'https://buyjastsell.app/privacidad',
    ]);
    final termsCheckbox = find.byKey(const ValueKey('register-terms-checkbox'));
    final privacyCheckbox = find.byKey(
      const ValueKey('register-privacy-checkbox'),
    );
    expect(
      find.byKey(const ValueKey('register-image-consent-checkbox')),
      findsNothing,
    );
    expect(tester.widget<Checkbox>(termsCheckbox).value, isFalse);
    expect(tester.widget<Checkbox>(privacyCheckbox).value, isFalse);

    await tester.ensureVisible(termsCheckbox);
    await tester.tap(termsCheckbox);
    await tester.pump();
    expect(tester.widget<Checkbox>(termsCheckbox).value, isTrue);
    expect(tester.widget<Checkbox>(privacyCheckbox).value, isFalse);

    await tester.ensureVisible(privacyCheckbox);
    await tester.tap(privacyCheckbox);
    await tester.pump();
    expect(tester.widget<Checkbox>(termsCheckbox).value, isTrue);
    expect(tester.widget<Checkbox>(privacyCheckbox).value, isTrue);
  });
}
