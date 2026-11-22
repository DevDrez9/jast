import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_call.dart';
import '../../../../core/network/dto/lives.dart';
import '../../../../core/providers/store_provider.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/error_state.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../application/lives_providers.dart';

class LiveEarningsScreen extends ConsumerStatefulWidget {
  const LiveEarningsScreen({super.key});

  @override
  ConsumerState<LiveEarningsScreen> createState() => _LiveEarningsScreenState();
}

class _LiveEarningsScreenState extends ConsumerState<LiveEarningsScreen> {
  bool _busy = false;

  Future<void> _withdraw(LiveEarningsDto earnings) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await ref.read(bankDetailsProvider.notifier).load();
      if (!mounted) return;
      final bank = ref.read(bankDetailsProvider).firstOrNull;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Confirmar retiro'),
          content: Text([
            formatBs(earnings.available),
            if (bank != null)
              '${bank.bankName} ? ${bank.maskedAccountNumber}'
            else
              'Agrega una cuenta bancaria para recibir el retiro.',
          ].join('\n')),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: bank == null ? null : () => Navigator.pop(dialogContext, true),
              child: const Text('Confirmar'),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;
      await ref.read(withdrawLiveEarningsProvider)();
      if (mounted) _notice('Retiro solicitado');
    } catch (error) {
      if (mounted) _notice(apiErrorText(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _notice(String message) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(message)));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Ganancias de regalos')),
      body: SafeArea(
        child: ref.watch(liveEarningsProvider).when(
          loading: () => const ListRowSkeleton(),
          error: (error, _) => ErrorState.fromError(
            error, onRetry: () => ref.invalidate(liveEarningsProvider),
          ),
          data: (value) => RefreshIndicator(
            onRefresh: () async => ref.refresh(liveEarningsProvider.future),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSpacing.margin),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('Disponible para retirar', style: theme.titleMedium),
                        Text(formatBs(value.available), style: AppTypography.priceHero),
                        const SizedBox(height: AppSpacing.sm),
                        LinearProgressIndicator(
                          value: value.minimumBs > 0
                              ? (value.available / value.minimumBs).clamp(0.0, 1.0)
                              : 1,
                        ),
                        if (value.missingBs > 0)
                          Text('Te faltan ${formatBs(value.missingBs)}'),
                        const SizedBox(height: AppSpacing.md),
                        PrimaryButton(
                          text: 'Retirar',
                          isLoading: _busy,
                          onPressed: value.canWithdraw && !_busy
                              ? () => _withdraw(value)
                              : null,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text('Jast se queda con una parte de cada regalo (50 % por defecto). Puedes retirar desde ${formatBs(value.minimumBs)}'),
                const SizedBox(height: AppSpacing.lg),
                Text('Desglose por live', style: theme.titleMedium),
                if (value.byLive.isEmpty) const Text('Todav?a no recibiste regalos.'),
                for (final live in value.byLive) ...[
                  ListTile(
                    title: Text(live.title),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _MoneyLine('Regalos recibidos', live.grossBs),
                        _MoneyLine('Parte de Jast', live.platformBs),
                        _MoneyLine('Tu ganancia', live.netBs),
                      ],
                    ),
                  ),
                  const Divider(),
                ],
                const SizedBox(height: AppSpacing.lg),
                Text('Historial de retiros', style: theme.titleMedium),
                if (value.payouts.isEmpty) const Text('Todav?a no tienes retiros.'),
                for (final payout in value.payouts) ...[
                  ListTile(
                    title: Text(formatBs(payout.amount), style: AppTypography.price),
                    subtitle: payout.createdAt == null
                        ? null
                        : Text(formatDateTime(payout.createdAt!.toLocal())),
                    trailing: Text(switch (payout.status) {
                      'PENDING' => 'Pendiente',
                      'PROCESSING' => 'Procesando',
                      'PAID' => 'Pagado',
                      'FAILED' => 'Fallido',
                      _ => 'Estado desconocido',
                    }),
                  ),
                  const Divider(),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MoneyLine extends StatelessWidget {
  const _MoneyLine(this.label, this.amount);
  final String label;
  final double amount;

  @override
  Widget build(BuildContext context) => Text.rich(TextSpan(
    text: '$label ',
    children: [TextSpan(text: formatBs(amount), style: AppTypography.priceSm)],
  ));
}
