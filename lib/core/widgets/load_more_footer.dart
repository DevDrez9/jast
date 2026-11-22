import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Pie de una lista paginada (`{ data, total, page, limit }`). Va al final
/// de un `ListView.builder`: como la lista lo construye recién al acercarse
/// al final, pide la página siguiente sola (scroll infinito). Si no hay más,
/// muestra cuántos se cargaron.
class LoadMoreFooter extends StatefulWidget {
  const LoadMoreFooter({
    super.key,
    required this.hasMore,
    required this.onLoadMore,
    required this.shown,
    required this.total,
    this.noun = 'resultados',
  });

  final bool hasMore;
  final Future<void> Function() onLoadMore;
  final int shown;
  final int total;
  final String noun;

  @override
  State<LoadMoreFooter> createState() => _LoadMoreFooterState();
}

class _LoadMoreFooterState extends State<LoadMoreFooter> {
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _maybeLoad();
  }

  @override
  void didUpdateWidget(covariant LoadMoreFooter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.shown != oldWidget.shown) _maybeLoad();
  }

  void _maybeLoad() {
    if (!widget.hasMore || _loading) return;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || _loading || !widget.hasMore) return;
      setState(() => _loading = true);
      await widget.onLoadMore();
      if (mounted) setState(() => _loading = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
      child: Center(
        child: widget.hasMore
            ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
            : widget.total > widget.shown || widget.total == 0
                ? const SizedBox.shrink()
                : Text(
                    '${widget.total} ${widget.noun}',
                    style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                  ),
      ),
    );
  }
}
