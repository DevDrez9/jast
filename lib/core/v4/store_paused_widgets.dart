import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../config/app_features.dart';
import '../theme/app_spacing.dart';
import '../widgets/primary_button.dart';
import 'v4_providers.dart';
import 'v4_widgets.dart';

class StorePausedBanner extends StatelessWidget {
  const StorePausedBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return V4Notice(
      tone: V4Tone.warning,
      icon: Icons.pause_circle_outline,
      text: AppFeatures.paymentsEnabled
          ? 'Tu tienda está pausada. No aparece en Jast y no puedes vender hasta que pagues tu plan.'
          : 'Tu tienda está pausada. Contacta con soporte para reactivarla.',
      action: AppFeatures.paymentsEnabled ? PrimaryButton(
        text: 'Pagar mi plan',
        onPressed: () => context.push('/subscriptions/mine'),
      ) : null,
    );
  }
}

class StorePausedGate extends ConsumerWidget {
  const StorePausedGate({
    super.key,
    required this.title,
    required this.explanation,
    required this.child,
  });

  final String title;
  final String explanation;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(storePausedProvider)) return child;
    return StorePausedScreen(title: title, explanation: explanation);
  }
}

class StorePausedScreen extends StatelessWidget {
  const StorePausedScreen({
    super.key,
    required this.title,
    required this.explanation,
    this.action,
  });

  final String title;
  final String explanation;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.margin),
        children: [
          const StorePausedBanner(),
          const SizedBox(height: AppSpacing.md),
          Text(explanation),
          if (action != null) action!,
        ],
      ),
    );
  }
}
