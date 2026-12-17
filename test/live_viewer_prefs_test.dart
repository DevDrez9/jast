import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/features/lives/application/live_viewer_prefs.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'sin almacenamiento usa los valores iniciales y conserva cambios',
    () async {
      final container = ProviderContainer(
        overrides: [
          liveViewerPrefsProvider.overrideWith(
            () => LiveViewerPrefsNotifier(
              loadStorage: () async => throw StateError('Sin almacenamiento'),
            ),
          ),
        ],
      );
      addTearDown(container.dispose);
      expect(container.read(liveViewerPrefsProvider).commentsOpen, true);
      container.read(liveViewerPrefsProvider.notifier).setCommentsOpen(false);
      await Future<void>.delayed(Duration.zero);
      expect(container.read(liveViewerPrefsProvider).commentsOpen, false);
    },
  );

  test('la carga tardía respeta los cambios hechos mientras se leía', () async {
    SharedPreferences.setMockInitialValues({
      'live_viewer_comments_open': true,
      'live_viewer_panel_open': true,
    });
    final prefs = await SharedPreferences.getInstance();
    final loading = Completer<SharedPreferences>();
    final container = ProviderContainer(
      overrides: [
        liveViewerPrefsProvider.overrideWith(
          () => LiveViewerPrefsNotifier(loadStorage: () => loading.future),
        ),
      ],
    );
    addTearDown(container.dispose);

    container.read(liveViewerPrefsProvider.notifier).setCommentsOpen(false);
    loading.complete(prefs);
    await Future<void>.delayed(Duration.zero);
    expect(container.read(liveViewerPrefsProvider).commentsOpen, false);
    expect(container.read(liveViewerPrefsProvider).panelOpen, isTrue);
    container.read(liveViewerPrefsProvider.notifier).setPanelOpen(false);
    await Future<void>.delayed(Duration.zero);
    await prefs.reload();
    expect(prefs.getBool('live_viewer_panel_open'), isFalse);
    expect(prefs.getBool('live_viewer_comments_open'), isFalse);
  });
}
