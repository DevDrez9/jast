import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/core/platform/ime_reset.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('devdrez.jota_store/ime');
  const delay = Duration(milliseconds: 50);
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late List<String> calls;
  late FocusNode first;
  late FocusNode second;
  late FocusNode nonText;

  setUp(() {
    calls = [];
    first = FocusNode();
    second = FocusNode();
    nonText = FocusNode();
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      return null;
    });
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
    first.dispose();
    second.dispose();
    nonText.dispose();
  });

  Future<ImeReset> mountFields(WidgetTester tester) async {
    final reset = ImeReset(FocusManager.instance);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              TextField(focusNode: first),
              TextField(focusNode: second),
              Focus(focusNode: nonText, child: const SizedBox()),
            ],
          ),
        ),
      ),
    );
    first.requestFocus();
    await tester.pump();
    return reset;
  }

  testWidgets('reinicia una vez al salir de un campo de texto', (tester) async {
    final reset = await mountFields(tester);
    nonText.requestFocus();
    await tester.pump();
    expect(calls, isEmpty);
    await tester.pump(delay);
    expect(calls, ['restartInput']);
    nonText.unfocus();
    await tester.pump();
    await tester.pump(delay);
    reset.dispose();
    expect(calls, ['restartInput']);
  });

  testWidgets('no reinicia cuando el foco pasa a otro campo', (tester) async {
    final reset = await mountFields(tester);
    second.requestFocus();
    await tester.pump();
    await tester.pump(delay);
    reset.dispose();
    expect(calls, isEmpty);
  });

  testWidgets('cancela el reinicio si el foco vuelve a un campo', (tester) async {
    final reset = await mountFields(tester);
    nonText.requestFocus();
    await tester.pump();
    second.requestFocus();
    await tester.pump();
    await tester.pump(delay);
    reset.dispose();
    expect(calls, isEmpty);
  });
}
