import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/core/config/app_env.dart';
import 'package:jota_store/core/providers/admin_provider.dart';
import 'package:jota_store/features/admin/presentation/screens/admin_users_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _setDemo(bool enabled) async {
  SharedPreferences.setMockInitialValues({'app_demo_mode': enabled});
  AppEnv.load(await SharedPreferences.getInstance());
}

void main() {
  testWidgets('el admin busca por celular y ve el número encontrado', (tester) async {
    final wasMock = AppEnv.useMock;
    await _setDemo(true);
    addTearDown(() => _setDemo(wasMock));
    await tester.pumpWidget(const ProviderScope(child: MaterialApp(home: AdminUsersScreen())));
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(tester.element(find.byType(AdminUsersScreen)));
    final user = container.read(adminUsersProvider).firstWhere((u) => u.phone.replaceAll(RegExp(r'\D'), '').length >= 8);
    final digits = user.phone.replaceAll(RegExp(r'\D'), '');
    final last8 = digits.substring(digits.length - 8);

    await tester.enterText(find.byType(TextField), '${last8.substring(0, 4)}-${last8.substring(4)}');
    await tester.pumpAndSettle();

    final shown = tester.widgetList<Text>(find.byType(Text))
        .map((text) => (text.data ?? '').replaceAll(RegExp(r'\D'), ''))
        .where((text) => text.length >= 8 && text.endsWith(last8));
    expect(shown, isNotEmpty);
    expect(find.textContaining(user.contact), findsOneWidget);
  });
}
