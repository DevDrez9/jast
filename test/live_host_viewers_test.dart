import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/features/lives/domain/live_viewers.dart';
import 'package:jota_store/features/lives/presentation/seller/live_host_hud.dart';

void main() {
  testWidgets('lists accounts and guests, polling only while open', (
    tester,
  ) async {
    var calls = 0;
    Future<LiveViewerList> load() async {
      calls++;
      return LiveViewerList.fromJson({
        'total': 3,
        'guests': 2,
        'viewers': [
          {
            'userId': 'u',
            'name': 'Ana',
            'avatarUrl': null,
            'joinedAt': DateTime.now()
                .subtract(const Duration(minutes: 3))
                .millisecondsSinceEpoch,
          },
        ],
      });
    }

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LiveHostOnAir(
            isLive: true,
            viewerCount: 3,
            likesCount: 0,
            loadViewers: load,
          ),
        ),
      ),
    );
    expect(calls, 0);
    await tester.tap(find.bySemanticsLabel(RegExp('Ver espectadores')));
    await tester.pumpAndSettle();
    expect(find.text('Espectadores · 3'), findsOneWidget);
    expect(find.text('Ana'), findsOneWidget);
    expect(find.text('hace 3 min'), findsOneWidget);
    expect(find.text('+ 2 invitados'), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
    expect(calls, 2);
    Navigator.pop(tester.element(find.text('Ana')));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 11));
    expect(calls, 2);
  });
  testWidgets('retries after an error and shows a guest-only audience', (
    tester,
  ) async {
    var attempts = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LiveHostOnAir(
            isLive: true,
            viewerCount: 4,
            likesCount: 0,
            loadViewers: () async {
              if (++attempts == 1) throw StateError('offline');
              return LiveViewerList.fromJson({
                'total': 4,
                'guests': 4,
                'viewers': [],
              });
            },
          ),
        ),
      ),
    );
    await tester.tap(find.bySemanticsLabel(RegExp('Ver espectadores')));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Reintentar'));
    await tester.pumpAndSettle();
    expect(find.text('Aún no hay espectadores con cuenta'), findsOneWidget);
    expect(find.text('+ 4 invitados'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
