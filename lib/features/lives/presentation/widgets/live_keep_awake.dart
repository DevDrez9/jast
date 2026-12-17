import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

final liveWakelockToggleProvider = Provider<Future<void> Function(bool)>(
  (ref) =>
      (enabled) => WakelockPlus.toggle(enable: enabled),
);

final _liveWakelockProvider = Provider(
  (ref) => _LiveWakelock(ref.watch(liveWakelockToggleProvider)),
);

class _LiveWakelock {
  _LiveWakelock(this._toggle);

  final Future<void> Function(bool) _toggle;
  final _owners = <Object>{};
  Future<void> _pending = Future<void>.value();
  bool _enabled = false;

  void update(Object owner, {required bool active}) {
    final changed = active ? _owners.add(owner) : _owners.remove(owner);
    if (!changed) return;
    // Serialize platform changes and use the latest demand when rooms swap.
    _pending = _pending.then((_) async {
      final enabled = _owners.isNotEmpty;
      if (_enabled == enabled) return;
      try {
        await _toggle(enabled);
        _enabled = enabled;
      } on MissingPluginException {
        // The platform may not implement screen wakelock.
      } on PlatformException catch (error) {
        if (kDebugMode) debugPrint('Live screen wakelock: ${error.code}');
      }
    });
  }
}

/// Holds the shared screen wakelock while this live is visible and foregrounded.
class LiveKeepAwake extends ConsumerStatefulWidget {
  const LiveKeepAwake({super.key, required this.active});

  final bool active;

  @override
  ConsumerState<LiveKeepAwake> createState() => _LiveKeepAwakeState();
}

class _LiveKeepAwakeState extends ConsumerState<LiveKeepAwake>
    with WidgetsBindingObserver {
  late final _wakelock = ref.read(_liveWakelockProvider);
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  void _sync(AppLifecycleState? lifecycle) {
    _wakelock.update(
      this,
      active:
          widget.active &&
          _visible &&
          (lifecycle == null ||
              lifecycle == AppLifecycleState.resumed ||
              lifecycle == AppLifecycleState.inactive),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => _sync(state);

  @override
  Widget build(BuildContext context) {
    // Opaque routes mute the underlying route. Sheets and dialogs leave it visible.
    _visible = TickerMode.of(context);
    _sync(WidgetsBinding.instance.lifecycleState);
    return const SizedBox.shrink();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _wakelock.update(this, active: false);
    super.dispose();
  }
}
