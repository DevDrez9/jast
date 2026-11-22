import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';

class QrCountdown extends StatefulWidget {
  const QrCountdown({super.key, required this.expiresAt, this.now = DateTime.now});

  final DateTime expiresAt;
  final DateTime Function() now;

  @override
  State<QrCountdown> createState() => _QrCountdownState();
}

class _QrCountdownState extends State<QrCountdown> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final remaining = widget.expiresAt.difference(widget.now());
    final seconds = remaining.isNegative ? 0 : (remaining.inMilliseconds + 999) ~/ 1000;
    return Text(
      'Válido por ${formatCountdown(seconds)}',
      style: Theme.of(context).textTheme.labelLarge?.copyWith(
        color: seconds < 60 ? AppColors.warningDark : AppColors.textSecondary,
      ),
    );
  }
}
