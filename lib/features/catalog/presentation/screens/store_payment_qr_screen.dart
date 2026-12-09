import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/config/app_env.dart';
import '../../../../core/error/app_exception.dart';
import '../../../../core/network/api/payment_qr_api.dart';
import '../../../../core/network/api_call.dart';
import '../../../../core/network/dto/payment_qr.dart';
import '../../../../core/network/storage_repository.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/v4/v4_widgets.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../chat/payment_qr_widgets.dart';

class StorePaymentQrScreen extends ConsumerStatefulWidget {
  const StorePaymentQrScreen({super.key});

  static const route = '/store/payment-qr';

  @override
  ConsumerState<StorePaymentQrScreen> createState() => _StorePaymentQrScreenState();
}

class _StorePaymentQrScreenState extends ConsumerState<StorePaymentQrScreen> {
  late Future<PaymentQrDto> _current;
  String? _draftUrl;
  DateTime? _draftDate;
  bool _busy = false;

  PaymentQrApi get _api => ref.read(paymentQrApiProvider);

  @override
  void initState() {
    super.initState();
    _current = _api.load();
  }

  Future<void> _run(Future<void> Function() operation) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await operation();
    } catch (error) {
      if (mounted) _notice(apiErrorText(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _notice(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _pick() => _run(() async {
    final file = await pickPhoto(source: ImageSource.gallery);
    if (file == null || !mounted) return;
    final url = AppEnv.useMock
        ? 'data:image/jpeg;base64,${base64Encode(await file.readAsBytes())}'
        : await ref.read(storageRepositoryProvider).upload(file, UploadContext.profiles);
    if (url.isEmpty) throw ServerException('No se recibió la dirección de la imagen.');
    if (mounted) setState(() => _draftUrl = url);
  });

  Future<void> _chooseDate(DateTime initial, DateTime first, DateTime last) async {
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: last,
      helpText: 'Elige la fecha de vencimiento',
    );
    if (mounted && date != null) setState(() => _draftDate = date);
  }

  void _apply(PaymentQrDto saved, String message) {
    if (!mounted) return;
    setState(() {
      _current = Future.value(saved);
      _draftUrl = null;
      _draftDate = null;
    });
    _notice(message);
  }

  Future<void> _delete() => _run(() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('¿Eliminar QR de cobro?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _api.delete();
    _apply(const PaymentQrDto(), 'QR eliminado');
  });

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('QR de cobro')),
    body: FutureBuilder<PaymentQrDto>(
      future: _current,
      builder: (context, snapshot) => V4Async<PaymentQrDto>(
        value: snapshot.connectionState != ConnectionState.done
            ? const AsyncLoading()
            : snapshot.hasError
                ? AsyncError(snapshot.error!, snapshot.stackTrace ?? StackTrace.empty)
                : AsyncData(snapshot.requireData),
        onRetry: () => setState(() => _current = _api.load()),
        builder: _buildForm,
      ),
    ),
  );

  Widget _buildForm(PaymentQrDto qr) {
    final now = DateTime.now();
    final first = DateTime(now.year, now.month, now.day + 1);
    final lastYear = now.year + 2;
    final last = DateTime(
      lastYear,
      now.month,
      min(now.day, DateUtils.getDaysInMonth(lastYear, now.month)),
    );
    final storedDate = qr.expiresAt;
    final storedDay = storedDate == null ? null : DateUtils.dateOnly(storedDate);
    final selected = _draftDate ?? storedDay;
    final date = selected != null && !selected.isBefore(first) && !selected.isAfter(last)
        ? selected
        : DateTime(now.year, now.month, now.day + 30);
    final imageUrl = _draftUrl ?? qr.imageUrl;
    final edited = _draftUrl != null || _draftDate != null;
    final expired = qr.isExpiredAt(now);
    final formattedExpiry = qr.formattedExpiry;
    final status = !qr.hasImage ? 'Sin QR' : expired ? 'Vencido' : 'Vigente';

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.margin),
        children: [
          V4Notice(
            tone: !qr.hasImage ? V4Tone.info : expired ? V4Tone.warning : V4Tone.success,
            text: qr.hasImage && formattedExpiry != null
                ? '$status · vence el $formattedExpiry'
                : status,
          ),
          const SizedBox(height: AppSpacing.md),
          if (imageUrl != null && imageUrl.isNotEmpty)
            Center(child: PaymentQrImage(url: imageUrl)),
          TextButton.icon(
            onPressed: _busy ? null : _pick,
            icon: const Icon(Icons.photo_library_outlined),
            label: Text(imageUrl?.isNotEmpty == true ? 'Reemplazar imagen' : 'Subir imagen'),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.calendar_today_outlined),
            title: const Text('Fecha de vencimiento'),
            subtitle: Text(PaymentQrDto(expiresAt: date).formattedExpiry!),
            onTap: _busy ? null : () => _chooseDate(date, first, last),
          ),
          const SizedBox(height: AppSpacing.md),
          if (_busy) const LinearProgressIndicator(),
          PrimaryButton(
            text: 'Guardar',
            onPressed: _busy || !edited || imageUrl == null || imageUrl.isEmpty
                ? null
                : () => _run(() async {
                    final expiresAt = DateTime(date.year, date.month, date.day, 23, 59, 59, 999);
                    final saved = await _api.save(imageUrl, expiresAt);
                    _apply(saved, 'QR guardado');
                  }),
          ),
          if (qr.hasImage)
            TextButton(
              onPressed: _busy ? null : _delete,
              child: const Text('Eliminar QR'),
            ),
        ],
      ),
    );
  }
}
