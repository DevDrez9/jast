import 'dart:async';
import 'dart:math';

class LiveLikesBatcher {
  LiveLikesBatcher(this._send, {this.onPendingChanged, this.budget});

  final void Function(int) _send;
  final void Function(bool)? onPendingChanged;
  final LiveLikesBudget? budget;
  Timer? _timer;
  int _pending = 0;
  bool _connected = false;

  void add(int count) {
    if (count <= 0) return;
    final wasEmpty = _pending == 0;
    _pending += count;
    if (wasEmpty) onPendingChanged?.call(true);
    _schedule();
  }

  void resume() {
    _connected = true;
    _schedule();
  }

  void pause() {
    _connected = false;
    _timer?.cancel();
    _timer = null;
  }

  void clear() {
    if (_pending == 0) return;
    _pending = 0;
    onPendingChanged?.call(false);
  }

  void _schedule() {
    if (_connected && _pending > 0) {
      _timer ??= Timer(const Duration(seconds: 1), _flush);
    }
  }

  void _flush() {
    _timer = null;
    final requested = min(30, _pending);
    var remaining = budget?.reserve(requested) ?? requested;
    while (remaining > 0 && _connected) {
      // Microlive admite hasta 20 por mensaje y 30 por segundo.
      final count = min(20, remaining);
      _send(count);
      _pending -= count;
      remaining -= count;
    }
    if (_pending == 0) onPendingChanged?.call(false);
    _schedule();
  }
}

// El límite del servidor es por usuario, incluso al cambiar de sala
// mientras la conexión anterior termina de enviar su cola.
class LiveLikesBudget {
  LiveLikesBudget(this._elapsed);

  final Duration Function() _elapsed;
  final _sent = <(Duration, int)>[];

  int reserve(int requested) {
    final now = _elapsed();
    _sent.removeWhere((entry) => now - entry.$1 >= const Duration(seconds: 1));
    final used = _sent.fold(0, (total, entry) => total + entry.$2);
    final allowed = min(requested, 30 - used);
    if (allowed > 0) _sent.add((now, allowed));
    return allowed;
  }
}
