import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/core/constants/app_enums.dart';
import 'package:jota_store/core/error/app_exception.dart';
import 'package:jota_store/core/network/api/support_api.dart';
import 'package:jota_store/core/network/dto/dto.dart';
import 'package:jota_store/core/widgets/report_sheet.dart';

class _SupportApi implements SupportApi {
  _SupportApi({this.error});

  final AppException? error;
  final reports = <CreateReportDto>[];

  @override
  Future<void> createReport(CreateReportDto body) async {
    reports.add(body);
    if (error case final failure?) throw failure;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _openSheet(
  WidgetTester tester,
  _SupportApi api, {
  bool signedIn = true,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [supportApiProvider.overrideWithValue(api)],
      child: MaterialApp(
        home: Scaffold(
          body: Consumer(
            builder: (context, ref, _) => TextButton(
              onPressed: () => showReportSheet(
                context,
                ref,
                entityType: SupportEntityType.live,
                relatedEntityId: 'live-1',
                login: (_) async => signedIn,
              ),
              child: const Text('Reportar live'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Reportar live'));
  await tester.pumpAndSettle();
}

Future<void> _selectReason(WidgetTester tester, String reason) async {
  await tester.tap(find.byType(DropdownButtonFormField<String>));
  await tester.pumpAndSettle();
  await tester.tap(find.text(reason).last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('envía el motivo y el texto y confirma el reporte', (
    tester,
  ) async {
    final api = _SupportApi();
    await _openSheet(tester, api);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
    await _selectReason(tester, 'Fraude o estafa');
    await tester.enterText(find.byType(TextField), '  Pide un depósito  ');
    await tester.tap(find.widgetWithText(FilledButton, 'Enviar reporte'));
    await tester.pumpAndSettle();

    expect(api.reports.single.toJson(), {
      'entityType': 'LIVE',
      'relatedEntityId': 'live-1',
      'reason': 'FRAUDE: Pide un depósito',
    });
    expect(find.byType(ReportSheet), findsNothing);
    expect(
      find.text('Gracias, revisaremos tu reporte en menos de 24 horas.'),
      findsOneWidget,
    );
  });

  testWidgets('muestra el reporte duplicado y acepta un motivo sin texto', (
    tester,
  ) async {
    const duplicate = 'Ya reportaste esto; soporte lo está revisando';
    final api = _SupportApi(error: ValidationException(duplicate));
    await _openSheet(tester, api);
    await _selectReason(tester, 'Otro');
    await tester.tap(find.widgetWithText(FilledButton, 'Enviar reporte'));
    await tester.pumpAndSettle();

    expect(api.reports.single.reason, 'OTRO: ');
    expect(find.text(duplicate), findsOneWidget);
    expect(find.byType(ReportSheet), findsOneWidget);
  });

  testWidgets('mantiene el reporte cerrado si se cancela la sesión', (
    tester,
  ) async {
    final api = _SupportApi();
    await _openSheet(tester, api, signedIn: false);
    expect(find.byType(ReportSheet), findsNothing);
    expect(api.reports, isEmpty);
  });
}
