import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/home_location_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';

/// «Mostrando La Paz ▾» en el inicio. La ciudad sale sola del GPS al abrir
/// la app; al tocarla se puede cambiar a mano, volver a usar la ubicación
/// o ver todo Bolivia.
class HomeCityButton extends ConsumerWidget {
  const HomeCityButton({super.key});

  Future<void> _open(BuildContext context, WidgetRef ref) async {
    FocusManager.instance.primaryFocus?.unfocus(); // el teclado no vuelve a tapar los resultados
    final current = ref.read(homeLocationProvider);
    final choice = await showModalBottomSheet<_Choice>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.8),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.only(bottom: AppSpacing.lg),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.margin, 0, AppSpacing.margin, AppSpacing.sm),
                child: Text('¿Qué ciudad quieres ver?', style: Theme.of(ctx).textTheme.headlineSmall),
              ),
              ListTile(
                leading: const Icon(Icons.my_location, color: AppColors.primary),
                title: const Text('Usar mi ubicación'),
                subtitle: const Text('La elegimos sola cada vez que abres la app'),
                onTap: () => Navigator.of(ctx).pop(const _Choice.gps()),
              ),
              ListTile(
                leading: const Icon(Icons.public),
                title: const Text('Todo Bolivia'),
                trailing: current.national ? const Icon(Icons.check, color: AppColors.primary) : null,
                onTap: () => Navigator.of(ctx).pop(const _Choice.city(null)),
              ),
              const Divider(),
              for (final city in kHomeCities.keys)
                ListTile(
                  leading: const Icon(Icons.location_city_outlined),
                  title: Text(city),
                  trailing: !current.national && current.city == city ? const Icon(Icons.check, color: AppColors.primary) : null,
                  onTap: () => Navigator.of(ctx).pop(_Choice.city(city)),
                ),
            ],
          ),
        ),
      ),
    );
    if (choice == null) return;
    HapticFeedback.selectionClick();
    final notifier = ref.read(homeLocationProvider.notifier);
    if (choice.useGps) {
      final warning = await notifier.detect();
      if (warning != null && context.mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(warning)));
      }
      return;
    }
    final city = choice.city;
    await notifier.choose(city == null ? null : kHomeCities[city], city ?? '');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final location = ref.watch(homeLocationProvider);
    final detecting = ref.watch(homeLocationDetectingProvider);
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.full),
      onTap: () => _open(context, ref),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              location.source == HomeLocationSource.gps ? Icons.near_me : Icons.location_on_outlined,
              size: 16,
              color: AppColors.primaryDark,
            ),
            const SizedBox(width: AppSpacing.xs),
            Flexible(
              child: Text(
                'Mostrando ${location.label}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelMedium?.copyWith(color: AppColors.primaryDark),
              ),
            ),
            if (detecting) ...[
              const SizedBox(width: AppSpacing.xs),
              const SizedBox.square(dimension: 12, child: CircularProgressIndicator(strokeWidth: 1.5)),
            ] else
              const Icon(Icons.expand_more, size: 18, color: AppColors.primaryDark),
          ],
        ),
      ),
    );
  }
}

class _Choice {
  const _Choice.gps()
      : useGps = true,
        city = null;
  const _Choice.city(this.city) : useGps = false;

  final bool useGps;

  /// null = Todo Bolivia.
  final String? city;
}
