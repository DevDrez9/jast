import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/core/router/app_router.dart';

void main() {
  testWidgets('Page navigation clears the old focus and preserves autofocus', (
    tester,
  ) async {
    final navigator = GlobalKey<NavigatorState>();
    final searchFocus = FocusNode();
    final detailFocus = FocusNode();
    final replacementFocus = FocusNode();
    addTearDown(searchFocus.dispose);
    addTearDown(detailFocus.dispose);
    addTearDown(replacementFocus.dispose);

    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigator,
        navigatorObservers: [UnfocusOnPushObserver()],
        home: Scaffold(body: TextField(focusNode: searchFocus)),
      ),
    );
    await tester.tap(find.byType(TextField));
    await tester.pumpAndSettle();
    expect(searchFocus.hasFocus, isTrue);

    navigator.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          body: TextField(focusNode: detailFocus, autofocus: true),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(searchFocus.hasFocus, isFalse);
    expect(detailFocus.hasPrimaryFocus, isTrue);

    navigator.currentState!.pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          body: TextField(focusNode: replacementFocus, autofocus: true),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(replacementFocus.hasPrimaryFocus, isTrue);

    navigator.currentState!.pop();
    await tester.pumpAndSettle();
    expect(searchFocus.hasFocus, isFalse);
  });

  for (final remove in [false, true]) {
    testWidgets('${remove ? 'Removing' : 'Popping'} a page clears retained focus', (
      tester,
    ) async {
      final navigator = GlobalKey<NavigatorState>();
      final focus = FocusNode();
      addTearDown(focus.dispose);
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navigator,
          navigatorObservers: [UnfocusOnPushObserver()],
          home: Scaffold(body: TextField(focusNode: focus)),
        ),
      );
      final route = MaterialPageRoute<void>(
        requestFocus: false,
        builder: (_) => const Scaffold(),
      );
      navigator.currentState!.push(route);
      await tester.pumpAndSettle();

      // Simulate focus retained by a field on the previous page.
      focus.requestFocus();
      await tester.pumpAndSettle();
      expect(focus.hasPrimaryFocus, isTrue);

      if (remove) {
        navigator.currentState!.removeRoute(route);
      } else {
        navigator.currentState!.pop();
      }
      await tester.pumpAndSettle();
      expect(focus.hasFocus, isFalse);
      expect(tester.testTextInput.isVisible, isFalse);
    });
  }
}
