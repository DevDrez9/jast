import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:jota_store/core/config/app_env.dart';
import 'package:jota_store/core/error/app_exception.dart';
import 'package:jota_store/core/network/api_call.dart';
import 'package:jota_store/core/theme/app_colors.dart';
import 'package:jota_store/core/theme/app_spacing.dart';
import 'package:jota_store/core/theme/app_typography.dart';
import 'package:jota_store/core/utils/formatters.dart';
import 'package:jota_store/core/widgets/empty_state.dart';
import 'package:jota_store/core/widgets/error_state.dart';
import 'package:jota_store/core/widgets/primary_button.dart';
import 'package:jota_store/core/widgets/skeleton.dart';

AppBar adminLivesBar(BuildContext context, String title) => AppBar(
  title: Text(
    title,
    style: Theme.of(context).textTheme.titleLarge?.copyWith(
      color: AppColors.textInverse,
      fontWeight: FontWeight.bold,
    ),
  ),
  backgroundColor: AppColors.secondary,
  foregroundColor: AppColors.textInverse,
  iconTheme: const IconThemeData(color: AppColors.textInverse),
);

void adminLivesNotice(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

Future<bool> confirmAdminLiveAction(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
  bool destructive = false,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: destructive
                ? FilledButton.styleFrom(
                    backgroundColor: AppColors.error,
                    foregroundColor: AppColors.textInverse,
                  )
                : null,
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;

abstract class AdminLivesListState<W extends ConsumerStatefulWidget, T>
    extends ConsumerState<W> {
  late Future<T> pending;
  bool busy = false;

  Future<T> load();

  @override
  void initState() {
    super.initState();
    pending = load();
  }

  void reload() => setState(() => pending = load());

  Future<void> mutate(Future<String> Function() action) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final message = await action();
      if (!mounted) return;
      reload();
      adminLivesNotice(context, message);
    } catch (error) {
      if (mounted) adminLivesNotice(context, adminLiveErrorText(error));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget results(Widget Function(T) content) => FutureBuilder<T>(
    future: pending,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return ListView(
          children: const [
            ListRowSkeleton(),
            ListRowSkeleton(),
            ListRowSkeleton(),
          ],
        );
      }
      if (snapshot.hasError) {
        return ErrorState.fromError(snapshot.error!, onRetry: reload);
      }
      return content(snapshot.requireData);
    },
  );
}

Widget adminEmpty(String title, String action, VoidCallback? onAction) =>
    EmptyState(
      title: title,
      message: 'Aquí aparecerán los resultados.',
      actionText: action,
      onAction: onAction,
    );

Widget adminRows(List<Widget> rows) => ListView.separated(
  padding: const EdgeInsets.only(bottom: AppSpacing.lg),
  itemCount: rows.length,
  itemBuilder: (_, index) => rows[index],
  separatorBuilder: (_, _) => const Divider(height: 1, color: AppColors.border),
);

Widget adminPageControls(LivePageInfo info, ValueChanged<int> onPage) => Row(
  mainAxisAlignment: MainAxisAlignment.center,
  children: [
    IconButton(
      tooltip: 'Página anterior',
      onPressed: info.page > 1 ? () => onPage(info.page - 1) : null,
      icon: const Icon(Icons.chevron_left),
    ),
    Text('${info.page} de ${info.pages}'),
    IconButton(
      tooltip: 'Página siguiente',
      onPressed: info.page < info.pages ? () => onPage(info.page + 1) : null,
      icon: const Icon(Icons.chevron_right),
    ),
  ],
);

typedef LivePageInfo = ({int page, int pages});

Widget adminFilter({
  required String? value,
  required Map<String?, String> options,
  required ValueChanged<String?> onChanged,
}) => Padding(
  padding: const EdgeInsets.all(AppSpacing.margin),
  child: DropdownButtonFormField<String>(
    initialValue: value ?? '',
    key: ValueKey(value),
    decoration: const InputDecoration(labelText: 'Estado'),
    items: [
      for (final entry in options.entries)
        DropdownMenuItem(value: entry.key ?? '', child: Text(entry.value)),
    ],
    onChanged: (selected) => onChanged(selected == '' ? null : selected),
  ),
);

class AdminField extends StatelessWidget {
  const AdminField(
    this.label,
    this.controller, {
    super.key,
    this.validator,
    this.keyboardType,
    this.onChanged,
  });

  final String label;
  final TextEditingController controller;
  final String? Function(String)? validator;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.md),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: AppSpacing.xs),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          onChanged: onChanged,
          validator: (value) => validator?.call((value ?? '').trim()),
        ),
      ],
    ),
  );
}

String? adminText(String value, int max, {bool optional = false}) {
  if (value.isEmpty && !optional) return 'Completa este campo.';
  return value.length > max ? 'Máximo $max caracteres.' : null;
}

String? adminInt(String value, int min, [int max = 2147483647]) {
  final number = int.tryParse(value, radix: 10);
  if (number == null || number < min || number > max) {
    return 'Ingresa un número entero entre $min y $max.';
  }
  return null;
}

double? adminDecimal(String value) =>
    double.tryParse(value.replaceAll(',', '.'));

String? validateAdminDecimal(
  String value,
  double min,
  int decimals, {
  double? max,
}) {
  final number = adminDecimal(value);
  final pattern = RegExp(r'^\d+(?:[.,]\d{1,' '$decimals})?' r'$');
  if (!pattern.hasMatch(value) || number == null || !number.isFinite) {
    return 'Ingresa un número con hasta $decimals decimales.';
  }
  if (number < min || (max != null && number > max)) {
    return max == null
        ? 'El mínimo es $min.'
        : 'Ingresa un valor entre $min y $max.';
  }
  return null;
}

String formatAdminNumber(double value, {int decimals = 2}) =>
    value.toStringAsFixed(decimals).replaceFirst('.', ',');

abstract class AdminEditorState<W extends ConsumerStatefulWidget>
    extends ConsumerState<W> {
  final form = GlobalKey<FormState>();
  final _controllers = <TextEditingController>[];
  bool saving = false;
  String? errorMessage;

  TextEditingController field([Object? value]) {
    final controller = TextEditingController(text: value?.toString());
    _controllers.add(controller);
    return controller;
  }

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> submit(Future<String?> Function() save) async {
    if (saving || !form.currentState!.validate()) return;
    setState(() {
      saving = true;
      errorMessage = null;
    });
    try {
      final message = await save();
      if (mounted && message != null) Navigator.pop(context, message);
    } catch (error) {
      if (mounted) setState(() => errorMessage = adminLiveErrorText(error));
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Widget editor(
    String title,
    List<Widget> fields,
    VoidCallback save, {
    String button = 'Guardar',
    bool disabled = false,
  }) => Scaffold(
    appBar: adminLivesBar(context, title),
    body: SafeArea(
      child: Form(
        key: form,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.margin),
          children: [
            ...fields,
            if (errorMessage case final message?)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: Text(
                  message,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: AppColors.error),
                ),
              ),
            PrimaryButton(
              text: button,
              isLoading: saving,
              onPressed: saving || disabled ? null : save,
            ),
          ],
        ),
      ),
    ),
  );
}

String adminLiveErrorText(Object error) =>
    error is AppException && error.statusCode == 429
    ? ErrorState.throttledMessage
    : apiErrorText(error);

String formatAdminBs(num amount) => formatBs(amount, forceDecimals: true);

TextStyle? adminAmountStyle(BuildContext context, {bool compact = false}) {
  if (AppEnv.useMock) {
    final theme = Theme.of(context).textTheme;
    return (compact ? theme.bodySmall : theme.titleMedium)?.copyWith(
      fontFamily: 'monospace',
    );
  }
  return compact ? AppTypography.priceSm : AppTypography.price;
}
