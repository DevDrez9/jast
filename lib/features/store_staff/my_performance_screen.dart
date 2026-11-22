import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/auth/auth_provider.dart';
import '../../core/auth/auth_state.dart';
import '../../core/providers/staff_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../catalog/presentation/models/catalog_mock_data.dart';
import 'staff_metrics_view.dart';
import '../../core/widgets/app_drawer.dart';

/// Mi desempeño como encargado (`GET /stores/staff/me/metrics`).
class MyPerformanceScreen extends ConsumerStatefulWidget {
  const MyPerformanceScreen({super.key});

  @override
  ConsumerState<MyPerformanceScreen> createState() => _MyPerformanceScreenState();
}

class _MyPerformanceScreenState extends ConsumerState<MyPerformanceScreen> {
  MetricsRange _range = MetricsRange.today;
  MetricsGranularity _granularity = MetricsGranularity.hour;

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final name = auth is AuthAuthenticated && auth.name.isNotEmpty ? auth.name : 'Encargado';
    final store = CatalogMockData.sellerOf(CatalogMockData.currentSellerId)?.storeName ?? 'la tienda';
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      drawer: const AppDrawer(),
      appBar: AppBar(title: const Text('Mi desempeño')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.margin, AppSpacing.margin, AppSpacing.margin, AppSpacing.bottomNavClearance),
        children: [
          Text('Encargado de $store', style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary)),
          const SizedBox(height: AppSpacing.md),
          MetricsFilters(
            range: _range,
            granularity: _granularity,
            onRange: (r) => setState(() => _range = r),
            onGranularity: (g) => setState(() => _granularity = g),
          ),
          const SizedBox(height: AppSpacing.lg),
          StaffMetricsSection(name: name, range: _range, granularity: _granularity, mine: true),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Cuenta cada respuesta tuya a un comprador que esperaba. Las respuestas automáticas no suman.',
            style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
          ),
        ],
      ),
    );
  }
}
