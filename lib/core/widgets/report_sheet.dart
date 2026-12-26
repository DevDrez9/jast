import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/require_login.dart';
import '../constants/app_enums.dart';
import '../network/api/support_api.dart';
import '../network/api_call.dart';
import '../network/dto/dto.dart';

Future<void> showReportSheet(
  BuildContext context,
  WidgetRef ref, {
  required SupportEntityType entityType,
  required String relatedEntityId,
  String? reference,
  Future<bool> Function(String reason)? login,
}) async {
  const reason = 'Inicia sesión para enviar un reporte.';
  final signedIn =
      await (login?.call(reason) ?? requireLogin(context, ref, reason: reason));
  if (!signedIn || !context.mounted) return;
  final api = ref.read(supportApiProvider);
  final sent = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => ReportSheet(
      submit: (reason) => api.createReport(
        CreateReportDto(
          entityType: entityType,
          relatedEntityId: relatedEntityId,
          reason: reference == null ? reason : '$reference\n$reason',
        ),
      ),
    ),
  );
  if (sent == true && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Gracias, revisaremos tu reporte en menos de 24 horas.'),
      ),
    );
  }
}

class ReportSheet extends StatefulWidget {
  const ReportSheet({super.key, required this.submit});

  final Future<void> Function(String reason) submit;

  @override
  State<ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends State<ReportSheet> {
  static const _reasons = {
    'SPAM': 'Spam',
    'CONTENIDO_INAPROPIADO': 'Contenido inapropiado u ofensivo',
    'FRAUDE': 'Fraude o estafa',
    'ACOSO': 'Acoso',
    'OTRO': 'Otro',
  };

  String? _reason;
  String _details = '';
  String? _error;
  bool _sending = false;

  Future<void> _send() async {
    final reason = _reason;
    if (reason == null || _sending) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    final error = await apiTry(
      () => widget.submit('$reason: ${_details.trim()}'),
    );
    if (!mounted) return;
    if (error == null) {
      if (ModalRoute.of(context)?.isCurrent == true)
        Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _sending = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Enviar reporte', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Motivo'),
            items: [
              for (final reason in _reasons.entries)
                DropdownMenuItem(value: reason.key, child: Text(reason.value)),
            ],
            onChanged: _sending
                ? null
                : (value) => setState(() => _reason = value),
          ),
          const SizedBox(height: 12),
          TextField(
            enabled: !_sending,
            maxLines: 3,
            maxLength: 4900,
            onChanged: (value) => _details = value,
            decoration: const InputDecoration(
              labelText: 'Detalles (opcional)',
              counterText: '',
            ),
          ),
          if (_error case final error?)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  error,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _reason == null || _sending ? null : _send,
            child: Text(_sending ? 'Enviando…' : 'Enviar reporte'),
          ),
        ],
      ),
    ),
  );
}
