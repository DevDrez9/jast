import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/live_room_event.dart';
import '../widgets/live_chat.dart';
import '../widgets/live_glass.dart';

class LiveActivityToasts extends StatefulWidget {
  const LiveActivityToasts(this.activity, {super.key});
  final Stream<LiveActivityBatch> activity;

  @override
  State<LiveActivityToasts> createState() => _LiveActivityToastsState();
}

class _LiveActivityToastsState extends State<LiveActivityToasts> {
  late StreamSubscription<LiveActivityBatch> _subscription;
  final _pending = <LiveNotice>[];
  LiveNotice? _current;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _subscription = widget.activity.listen(_enqueue);
  }

  @override
  void didUpdateWidget(LiveActivityToasts oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.activity == widget.activity) return;
    unawaited(_subscription.cancel());
    _timer?.cancel();
    _current = null;
    _pending.clear();
    _subscription = widget.activity.listen(_enqueue);
  }

  void _enqueue(LiveActivityBatch batch) {
    _pending.addAll(batch.notices);
    while (_pending.length > 2) {
      _pending.removeAt(0);
    }
    if (_current == null) _next();
  }

  void _next() {
    setState(() => _current = _pending.isEmpty ? null : _pending.removeAt(0));
    if (_current != null) {
      _timer = Timer(const Duration(milliseconds: 2200), _next);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    unawaited(_subscription.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final notice = _current;
    if (notice == null) return const SizedBox.shrink();
    return IgnorePointer(
      child: SafeArea(
        child: Align(
          alignment: const Alignment(0, -.52),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: LiveGlass(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    LiveAvatar(
                      name: notice.name,
                      url: notice.avatarUrl,
                      size: 26,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        notice.message,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: AppColors.textInverse),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
