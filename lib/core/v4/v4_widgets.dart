import '../config/app_features.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../error/app_exception.dart';
import '../network/api_call.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../widgets/error_state.dart';
import '../widgets/loading_indicator.dart';
import 'v4_providers.dart';

// Piezas comunes de las pantallas v4 (planes, rutas, depósito, admin…).

/// Pinta un `AsyncValue`: cargando, error con reintento o el contenido.
/// El reintento sube [v4RefreshProvider] (vuelve a pedir todo lo v4).
class V4Async<T> extends ConsumerWidget {
  const V4Async({super.key, required this.value, required this.builder, this.onRetry});

  final AsyncValue<T> value;
  final Widget Function(T data) builder;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Riverpod 3 reintenta solo un provider que falló y, mientras tanto, el
    // valor vuelve a «cargando»: sin datos previos se muestra el error con
    // «Reintentar» en vez de un spinner sin fin (prueba 05-11, Mis rutas).
    if (value.hasError && !value.hasValue) {
      return ErrorState.fromError(value.error!, onRetry: onRetry ?? () => bumpV4(ref));
    }
    return value.when(
      skipLoadingOnRefresh: true,
      skipLoadingOnReload: true,
      data: builder,
      loading: () => const Center(child: Padding(padding: EdgeInsets.all(AppSpacing.xl), child: LoadingIndicator())),
      error: (e, _) => ErrorState.fromError(e, onRetry: onRetry ?? () => bumpV4(ref)),
    );
  }
}

/// Tarjeta blanca con borde, la base de casi todas las pantallas v4.
class V4Card extends StatelessWidget {
  const V4Card({super.key, required this.child, this.padding = const EdgeInsets.all(AppSpacing.lg), this.color, this.borderColor, this.onTap});

  final Widget child;
  final EdgeInsets padding;
  final Color? color;
  final Color? borderColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final box = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: borderColor ?? AppColors.border),
      ),
      child: child,
    );
    if (onTap == null) return box;
    return Material(
      color: Colors.transparent,
      child: InkWell(borderRadius: BorderRadius.circular(AppRadius.lg), onTap: onTap, child: box),
    );
  }
}

/// Aviso de color (info, advertencia, error, éxito) con ícono.
class V4Notice extends StatelessWidget {
  const V4Notice({super.key, required this.text, this.icon = Icons.info_outline, this.leading, this.tone = V4Tone.info, this.action});

  final String text;
  final IconData icon;
  final Widget? leading;
  final V4Tone tone;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (tone) {
      V4Tone.info => (AppColors.primaryLight, AppColors.primaryDark),
      V4Tone.warning => (AppColors.warningLight, AppColors.warningDark),
      V4Tone.error => (AppColors.errorLight, AppColors.errorDark),
      V4Tone.success => (AppColors.successLight, AppColors.successDark),
      V4Tone.neutral => (AppColors.surfaceContainerLow, AppColors.textSecondary),
    };
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(AppRadius.md)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          leading ?? Icon(icon, size: 20, color: fg),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(text, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: fg)),
                if (action != null) ...[const SizedBox(height: AppSpacing.xs), action!],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

enum V4Tone { info, warning, error, success, neutral }

/// Fila «etiqueta ……… valor».
class V4Row extends StatelessWidget {
  const V4Row(this.label, this.value, {super.key, this.strong = false});
  final String label;
  final String value;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(label, style: t.bodyMedium?.copyWith(color: AppColors.textSecondary))),
          const SizedBox(width: AppSpacing.sm),
          Flexible(child: Text(value, textAlign: TextAlign.end, style: strong ? t.labelLarge : t.bodyMedium)),
        ],
      ),
    );
  }
}

/// Título de sección.
class V4SectionTitle extends StatelessWidget {
  const V4SectionTitle(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: AppSpacing.lg, bottom: AppSpacing.sm),
        child: Row(
          children: [
            Expanded(child: Text(text, style: Theme.of(context).textTheme.titleMedium)),
            if (trailing != null) trailing!,
          ],
        ),
      );
}

SnackBarAction? storePausedSnackAction(BuildContext context, Object? error) {
  if (!AppFeatures.paymentsEnabled) return null;
  // Los notifiers que usan apiTry devuelven el mensaje del backend.
  final paused = error is AppException
      ? error.isStorePausedForbidden
      : error == AppException.storePausedSellerMessage;
  if (!paused) return null;
  return SnackBarAction(
    label: 'Mi plan',
    onPressed: () {
      if (context.mounted) context.push('/subscriptions/mine');
    },
  );
}

/// Muestra el resultado de una acción: el error o el mensaje de éxito.
void v4Snack(BuildContext context, Object? error, [String? ok]) {
  final text = error == null ? ok : error is String ? error : apiErrorText(error);
  if (text == null || !context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(text),
      backgroundColor: error != null ? AppColors.errorDark : null,
      action: storePausedSnackAction(context, error),
    ));
}

/// Diálogo de confirmación. Devuelve true si confirmó.
Future<bool> v4Confirm(BuildContext context, {required String title, required String message, String confirm = 'Confirmar', bool destructive = false}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancelar')),
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          style: destructive ? TextButton.styleFrom(foregroundColor: AppColors.errorDark) : null,
          child: Text(confirm),
        ),
      ],
    ),
  );
  return ok == true;
}

/// Pide un texto (motivo de rechazo, falla de parada…). Null si canceló.
Future<String?> v4AskText(BuildContext context, {required String title, String hint = '', String confirm = 'Enviar', int minLength = 3, String? initial}) {
  final controller = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: 3,
          minLines: 1,
          decoration: InputDecoration(hintText: hint),
          onChanged: (_) => setState(() {}),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancelar')),
          TextButton(
            onPressed: controller.text.trim().length < minLength ? null : () => Navigator.of(ctx).pop(controller.text.trim()),
            child: Text(confirm),
          ),
        ],
      ),
    ),
  );
}

/// «14/10/2026».
String v4Day(DateTime? d) => d == null ? '—' : '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

/// «14/10 15:30».
String v4DayTime(DateTime? d) {
  if (d == null) return '—';
  final l = d.toLocal();
  return '${l.day.toString().padLeft(2, '0')}/${l.month.toString().padLeft(2, '0')} ${l.hour.toString().padLeft(2, '0')}:${l.minute.toString().padLeft(2, '0')}';
}

/// «15:30».
String v4Time(DateTime? d) {
  if (d == null) return '—';
  final l = d.toLocal();
  return '${l.hour.toString().padLeft(2, '0')}:${l.minute.toString().padLeft(2, '0')}';
}

/// Porcentaje sin decimales sobrantes: 8 → «8 %», 7.5 → «7,5 %».
String v4Percent(num p) {
  final s = p == p.roundToDouble() ? p.toInt().toString() : p.toStringAsFixed(1).replaceAll('.', ',');
  return '$s %';
}
