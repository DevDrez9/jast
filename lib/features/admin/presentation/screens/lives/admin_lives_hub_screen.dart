import '../../../../../core/config/app_features.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:jota_store/core/theme/app_colors.dart';

import 'admin_lives_widgets.dart';

class AdminLivesHubScreen extends StatelessWidget {
  const AdminLivesHubScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: adminLivesBar(context, 'Lives'),
    body: SafeArea(
      child: adminRows([
        for (final (label, icon, path) in const [
          ('Transmisiones', Icons.live_tv_outlined, 'broadcasts'),
          if (AppFeatures.liveGiftsEnabled) ...[
            ('Regalos', Icons.card_giftcard_outlined, 'gifts'),
            ('Monedas', Icons.toll_outlined, 'coins'),
            ('Pagos de regalos', Icons.receipt_long_outlined, 'gift-payouts'),
          ],
        ])
          ListTile(
            leading: Icon(icon, color: AppColors.primary),
            title: Text(label),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/admin/lives/$path'),
          ),
      ]),
    ),
  );
}
