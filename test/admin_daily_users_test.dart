import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:jota_store/core/auth/auth_provider.dart';
import 'package:jota_store/core/config/app_env.dart';
import 'package:jota_store/core/error/app_exception.dart';
import 'package:jota_store/core/mock/admin_daily_users_mock.dart';
import 'package:jota_store/core/network/api/admin_daily_users_api.dart';
import 'package:jota_store/core/network/api_client.dart';
import 'package:jota_store/core/network/dto/admin_daily_users.dart';
import 'package:jota_store/core/providers/admin_daily_users_provider.dart';
import 'package:jota_store/core/widgets/error_state.dart';
import 'package:jota_store/features/admin/presentation/screens/admin_daily_users_screen.dart';
import 'package:jota_store/features/admin/presentation/screens/admin_dashboard_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> _payload(int period, {int today = 1234, bool empty = false}) {
  final hasData = !empty;
  return {
    'timezone': 'America/La_Paz',
    'trackingSince': empty ? null : '2026-12-25',
    'summary': {
      'today': empty ? 0 : today,
      'yesterday': empty ? null : 0,
      'last7Days': empty ? 0 : 1347,
      'last30Days': empty ? 0 : 2486,
      'todayBuyers': empty ? 0 : today - 84,
      'todaySellers': empty ? 0 : 84,
      'todayGuests': empty ? 0 : 95,
      'todayNewAccounts': 12,
    },
    'days': [
      for (var offset = period - 1; offset >= 0; offset--)
        {
          'day': DateTime(2026, 12, 26 - offset).toIso8601String().substring(0, 10),
          'users': hasData && offset == 0 ? today : hasData && offset == 1 ? 0 : null,
          'buyers': hasData && offset == 0 ? today - 84 : hasData && offset == 1 ? 0 : null,
          'sellers': hasData && offset == 0 ? 84 : hasData && offset == 1 ? 0 : null,
          'guests': hasData && offset == 0 ? 95 : hasData && offset == 1 ? 0 : null,
          'newAccounts': offset == 0 ? 12 : 3,
        },
    ],
  };
}

AdminDailyUsers _data(int days, {int today = 1234, bool empty = false}) =>
    AdminDailyUsers.fromJson(_payload(days, today: today, empty: empty));

class _Repository implements AdminDailyUsersRepository {
  _Repository(this.load);

  final Future<AdminDailyUsers> Function(int) load;
  final requests = <int>[];

  @override
  Future<AdminDailyUsers> getDailyUsers(int days) {
    requests.add(days);
    return load(days);
  }
}

Future<void> _mount(
  WidgetTester tester,
  _Repository repository, {
  double textScale = 1,
}) => tester.pumpWidget(
  ProviderScope(
    overrides: [
      sessionScopeProvider.overrideWithValue('admin'),
      adminDailyUsersRepositoryProvider.overrideWithValue(repository),
    ],
    child: MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
        ),
        child: child!,
      ),
      home: const AdminDailyUsersScreen(),
    ),
  ),
);

Finder _bar(int day) =>
    find.byKey(ValueKey(('daily-users-bar', DateTime(2026, 12, day))));

Finder _inSheet(String text) => find.descendant(
  of: find.byType(BottomSheet),
  matching: find.text(text),
);

Future<void> _tap(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pump();
  await tester.tap(target);
}

void main() {
  test('la API envía days y conserva los null, cero y fechas puras', () async {
    final dio = Dio();
    addTearDown(dio.close);
    dio.interceptors.add(InterceptorsWrapper(onRequest: (request, handler) {
      expect(request.method, 'GET');
      expect(request.path, '/admin/stats/daily-users');
      expect(request.queryParameters, {'days': 7});
      handler.resolve(Response(requestOptions: request, data: _payload(7)));
    }));

    final data = await AdminDailyUsersApi(ApiClient(dio)).getDailyUsers(7);
    expect(data.timezone, 'America/La_Paz');
    expect(data.trackingSince, DateTime(2026, 12, 25));
    expect(data.days.length, 7);
    expect(data.days.last.day, DateTime(2026, 12, 26));
    final missing = data.days[data.days.length - 3];
    expect(missing.day, DateTime(2026, 12, 24));
    expect([missing.users, missing.buyers, missing.sellers, missing.guests],
        everyElement(isNull));
    expect(missing.newAccounts, 3);
    expect(data.days[data.days.length - 2].users, 0);
    expect(data.summary.yesterday, 0);
    expect(_data(7, empty: true).summary.yesterday, isNull);
  });

  test('el demo conserva los totales distintos al cambiar el periodo', () async {
    final mock = AdminDailyUsersMock();
    final week = await mock.getDailyUsers(7);
    final quarter = await mock.getDailyUsers(90);
    expect(quarter.days.length, 90);
    expect(quarter.days.first.users, isNull);
    expect(quarter.days.last.day, week.days.last.day);
    expect(quarter.summary.last7Days, week.summary.last7Days);
    expect(quarter.summary.last30Days, week.summary.last30Days);
    expect(week.summary.last7Days, lessThan(
      week.days.fold<int>(0, (total, day) => total + day.users!),
    ));
  });

  testWidgets('muestra el resumen y los totales del contrato', (tester) async {
    await _mount(tester, _Repository((days) async => _data(days)));
    await tester.pumpAndSettle();

    expect(find.text('Hoy'), findsOneWidget);
    expect(find.text('Ayer: 0'), findsOneWidget);
    expect(find.text('Compradores'), findsOneWidget);
    expect(find.text('Vendedores'), findsOneWidget);
    expect(find.text('Sin iniciar sesión (aprox.)'), findsOneWidget);
    expect(find.text('Cuentas nuevas'), findsOneWidget);
    expect(find.text('Últimos 7 días'), findsOneWidget);
    expect(find.text('Últimos 30 días'), findsOneWidget);
    expect(find.text('1.347'), findsOneWidget);
    expect(find.text('2.486'), findsOneWidget);
    expect(find.text('1.234'), findsWidgets);
    expect(find.text('Cada persona cuenta una vez por día. '
        'Contamos desde el 25 dic 2026.'), findsOneWidget);
  });

  testWidgets('mantiene el gráfico durante el cambio de periodo', (tester) async {
    final next = Completer<AdminDailyUsers>();
    final repository = _Repository((days) => days == 7
        ? next.future
        : Future.value(_data(days)));
    await _mount(tester, repository);
    await tester.pumpAndSettle();
    expect(repository.requests, [30]);

    await _tap(tester, find.text('7 días'));
    await tester.pump();
    expect(repository.requests, [30, 7]);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(_bar(26), findsOneWidget);
    expect(find.text('1.234'), findsWidgets);

    next.complete(_data(7, today: 1475));
    await tester.pumpAndSettle();
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.text('1.475'), findsWidgets);

    await _tap(tester, find.text('90 días'));
    await tester.pumpAndSettle();
    expect(repository.requests, [30, 7, 90]);
  });

  testWidgets('tocar una barra muestra el detalle de esa fecha', (tester) async {
    await _mount(tester, _Repository((days) async => _data(days)));
    await tester.pumpAndSettle();
    final semantics = tester.ensureSemantics();
    await tester.ensureVisible(_bar(26));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('26 dic 2026, 1.234 usuarios'), findsOneWidget);
    semantics.dispose();
    await _tap(tester, _bar(26));
    await tester.pumpAndSettle();

    for (final label in [
      '26 dic 2026', 'Usuarios', '1.234', 'Compradores', '1.150',
      'Vendedores', '84', 'Sin iniciar sesión (aprox.)', '95',
      'Cuentas nuevas', '12',
    ]) {
      expect(_inSheet(label), findsOneWidget);
    }
  });

  testWidgets('un día sin dato muestra Sin datos y conserva cuentas nuevas', (
    tester,
  ) async {
    await _mount(tester, _Repository((days) async => _data(days)));
    await tester.pumpAndSettle();
    expect(find.descendant(of: _bar(24), matching: find.text('Sin datos')), findsOneWidget);
    expect(find.descendant(of: _bar(25), matching: find.text('Sin datos')), findsNothing);
    await _tap(tester, _bar(24));
    await tester.pumpAndSettle();

    expect(_inSheet('24 dic 2026'), findsOneWidget);
    expect(_inSheet('Sin datos'), findsNWidgets(4));
    expect(_inSheet('3'), findsOneWidget);
    expect(_inSheet('0'), findsNothing);
  });

  testWidgets('muestra el estado vacío cuando el seguimiento aún no empieza', (
    tester,
  ) async {
    await _mount(tester, _Repository((days) async => _data(days, empty: true)));
    await tester.pumpAndSettle();
    expect(find.text('Todavía no hay datos. Empezarán a aparecer cuando la gente abra la app.'), findsOneWidget);
    expect(find.text('Actualizar'), findsOneWidget);
  });

  testWidgets('el error se puede reintentar manualmente', (tester) async {
    var fail = true;
    final repository = _Repository((days) async {
      if (fail) throw NetworkException('Revisa tu conexión.');
      return _data(days);
    });
    await _mount(tester, repository);
    await tester.pumpAndSettle();
    expect(find.text('Revisa tu conexión.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    expect(repository.requests, [30]);

    fail = false;
    await _tap(tester, find.text('Reintentar'));
    await tester.pumpAndSettle();
    expect(repository.requests, [30, 30]);
    expect(find.text('Hoy'), findsOneWidget);
  });

  testWidgets('404 y 429 tienen mensajes propios', (tester) async {
    final repository = _Repository((days) async {
      if (days == 30) throw ServerException('Not found', statusCode: 404);
      throw ThrottlingException('Too many requests');
    });
    await _mount(tester, repository);
    await tester.pumpAndSettle();
    expect(find.text('Esta función todavía no está disponible en el servidor.'), findsOneWidget);
    await _tap(tester, find.text('7 días'));
    await tester.pumpAndSettle();
    expect(find.text(ErrorState.throttledMessage), findsOneWidget);
  });

  testWidgets('cabe a 320 px con texto al 200 %, incluido el detalle', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await _mount(tester, _Repository((days) async => _data(days)), textScale: 2);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await _tap(tester, _bar(26));
    await tester.pumpAndSettle();
    expect(_inSheet('26 dic 2026'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Usuarios diarios es la primera entrada de gestión y navega', (
    tester,
  ) async {
    final previousDemo = AppEnv.useMock;
    SharedPreferences.setMockInitialValues({'app_demo_mode': true});
    final prefs = await SharedPreferences.getInstance();
    AppEnv.load(prefs);
    addTearDown(() async {
      await AppEnv.save(prefs, demo: previousDemo);
      AppEnv.load(prefs);
    });
    final router = GoRouter(
      initialLocation: '/admin',
      routes: [
        GoRoute(path: '/admin', builder: (_, _) => const AdminDashboardScreen()),
        GoRoute(path: '/admin/daily-users', builder: (_, _) => const AdminDailyUsersScreen()),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        sessionScopeProvider.overrideWithValue('admin'),
        adminDailyUsersRepositoryProvider.overrideWithValue(
          _Repository((days) async => _data(days)),
        ),
      ],
      child: MaterialApp.router(routerConfig: router),
    ));
    await tester.pumpAndSettle();

    final entry = find.text('Usuarios diarios');
    expect(find.byIcon(Icons.insights_outlined), findsOneWidget);
    expect(tester.getTopLeft(entry).dy, greaterThan(
      tester.getBottomLeft(find.text('Gestión de la plataforma')).dy,
    ));
    expect(tester.getTopLeft(entry).dy, lessThan(
      tester.getTopLeft(find.textContaining('Buscar órdenes')).dy,
    ));
    await _tap(tester, entry);
    await tester.pumpAndSettle();
    expect(find.byType(AdminDailyUsersScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
