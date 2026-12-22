/// Keeps the active controller, preloads the next, and retains the previous
/// only if it was already loaded. Disposal finishes before new allocations.
class VideoControllerWindow<T extends Object> {
  VideoControllerWindow({
    required int length,
    required T Function(int index) create,
    required Future<void> Function(T controller) dispose,
  }) : _length = length,
       _create = create,
       _dispose = dispose;

  int _length;
  int get length => _length;
  final T Function(int) _create;
  final Future<void> Function(T) _dispose;
  final _controllers = <int, T>{};
  Future<void> _pending = Future.value();
  int _revision = 0;
  bool _closed = false;

  T? operator [](int index) => _controllers[index];

  Future<void> resize(int length) {
    RangeError.checkNotNegative(length, 'length');
    _length = length;
    return _enqueue(
      () => Future.wait(
        _controllers.keys
            .where((index) => index >= _length)
            .toList()
            .map(_release),
      ),
    );
  }

  Future<void> clear() {
    _revision++;
    return _enqueue(
      () => Future.wait(_controllers.keys.toList().map(_release)),
    );
  }

  Future<void> select(int index, {bool reload = false}) {
    if (_closed) return _pending;
    RangeError.checkValueInInterval(index, 0, length - 1, 'index');
    final revision = ++_revision;
    return _enqueue(() async {
      if (revision != _revision) return;
      final outdated = _controllers.keys
          .where((key) => (key - index).abs() > 1 || (reload && key == index))
          .toList();
      await Future.wait(outdated.map(_release));
      if (revision != _revision) return;
      _controllers.putIfAbsent(index, () => _create(index));
      if (index + 1 < length) {
        _controllers.putIfAbsent(index + 1, () => _create(index + 1));
      }
    });
  }

  Future<void> close() {
    if (_closed) return _pending;
    _closed = true;
    _revision++;
    return _enqueue(
      () => Future.wait(_controllers.keys.toList().map(_release)),
    );
  }

  Future<void> _release(int index) async {
    await _dispose(_controllers[index]!);
    _controllers.remove(index);
  }

  Future<void> _enqueue(Future<void> Function() action) {
    final operation = _pending.then((_) => action());
    _pending = operation.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    return operation;
  }
}
