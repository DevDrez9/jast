import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/account_restriction_provider.dart';
import '../../core/auth/auth_provider.dart';
import '../../core/network/dto/account_restriction.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/primary_button.dart';

class AccountRestrictionView extends ConsumerWidget {
  const AccountRestrictionView({super.key, required this.restriction});

  final AccountRestriction restriction;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final until = restriction.suspendedUntil;
    return Scaffold(
      appBar: AppBar(title: Text(restriction.banned ? 'Cuenta bloqueada' : 'Cuenta suspendida')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.margin),
          children: [
            Text(restriction.reason, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: AppSpacing.md),
            Text(
              restriction.banned
                  ? 'El bloqueo de esta cuenta es definitivo.'
                  : 'Podrás volver a entrar el ${formatDateTime(until!.toLocal())}.',
            ),
            const SizedBox(height: AppSpacing.lg),
            PrimaryButton(
              text: 'Volver al inicio de sesión',
              onPressed: () async {
                await ref.read(authProvider.notifier).logout();
                if (context.mounted) ref.read(accountRestrictionProvider.notifier).state = null;
              },
            ),
          ],
        ),
      ),
    );
  }
}
