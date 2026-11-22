import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/auth/auth_provider.dart';
import '../../../../core/config/app_env.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/error/app_exception.dart';
import '../../../../core/network/api/coins_api.dart';
import '../../../../core/network/api/payment_intents_api.dart';
import '../../../../core/network/dto/lives.dart';
import '../../../../core/realtime/realtime_events.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/error_state.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../cart_checkout/presentation/widgets/payment_qr.dart';
import '../../application/lives_providers.dart';

typedef CoinPaymentResult = ({int coins, int balance});

String formatCoinCount(int count) =>
    NumberFormat.decimalPattern('en').format(count);

class LiveCoinPaymentScreen extends ConsumerStatefulWidget {
  const LiveCoinPaymentScreen({super.key, required this.package});

  final CoinPackageDto package;

  @override
  ConsumerState<LiveCoinPaymentScreen> createState() =>
      _LiveCoinPaymentScreenState();
}

class _LiveCoinPaymentScreenState extends ConsumerState<LiveCoinPaymentScreen> {
  final _earlyCredits = <String, CoinBalanceEvent>{};
  late final String? _session;
  CoinPurchasePaymentDto? _payment;
  String? _qr;
  Object? _error;
  Timer? _timer;
  bool _polling = false;
  bool _finished = false;
  bool _paid = false;
  bool _canReadIntent = true;
  String? _closedMessage;

  bool get _active =>
      mounted && !_finished && ref.read(sessionScopeProvider) == _session;

  @override
  void initState() {
    super.initState();
    _session = ref.read(sessionScopeProvider);
    ref.listenManual(realtimeEventsProvider, (_, next) {
      final event = next.asData?.value;
      if (!_active || event is! CoinBalanceEvent) return;
      final id = event.paymentIntentId;
      if (id == null) return;
      final payment = _payment;
      if (payment == null) {
        _earlyCredits[id] = event;
      } else if (id == payment.id) {
        _complete(event.balance, coins: event.coins);
      }
    });
    unawaited(_start());
  }

  Future<void> _start() async {
    if (_error != null) setState(() => _error = null);
    try {
      final package = widget.package;
      final CoinPurchasePaymentDto payment;
      if (AppEnv.useMock) {
        final id = 'demo-recarga-${DateTime.now().microsecondsSinceEpoch}';
        final bytes = await QrPainter(
          data: 'JAST-DEMO|$id',
          version: QrVersions.auto,
        ).toImageData(220);
        payment = CoinPurchasePaymentDto(
          id: id,
          status: 'AWAITING_PAYMENT',
          totalAmount: package.price,
          coins: package.totalCoins,
          qrCodeUrl: bytes == null
              ? null
              : base64Encode(
                  bytes.buffer.asUint8List(
                    bytes.offsetInBytes,
                    bytes.lengthInBytes,
                  ),
                ),
        );
      } else {
        payment =
            (await ref
                    .read(coinsApiProvider)
                    .purchase(PurchaseCoinsDto(packageId: package.id)))
                .payment;
        if (payment.id.isEmpty) {
          throw StateError('Falta el identificador del pago');
        }
      }

      if (!_active) return;
      setState(() {
        _payment = payment;
        _qr = payment.qrCodeUrl;
        _paid = payment.status == 'PAID';
      });
      final event = _earlyCredits[payment.id];
      _earlyCredits.clear();
      if (event != null) {
        _complete(event.balance, coins: event.coins);
      } else if (AppEnv.useMock) {
        _timer = Timer(const Duration(seconds: 4), () {
          if (!_active) return;
          final balance = ref
              .read(coinWalletProvider.notifier)
              .creditMock(payment.id, package.totalCoins);
          _complete(balance);
        });
      } else {
        _timer = Timer.periodic(const Duration(seconds: 4), (_) => _poll());
        unawaited(_poll());
      }
    } catch (error) {
      if (_active) setState(() => _error = error);
    }
  }

  Future<void> _poll() async {
    final payment = _payment;
    if (!_active || _polling || payment == null) return;
    _polling = true;
    try {
      final expiresAt = payment.qrExpiresAt;
      if (!_paid && expiresAt != null && !expiresAt.isAfter(DateTime.now())) {
        if (_closedMessage == null) {
          setState(
            () => _closedMessage =
                'El QR venció. Vuelve a Mis monedas para generar otro.',
          );
        }
        if (!_canReadIntent) _timer?.cancel();
      }
      if (!_paid && _canReadIntent) {
        final detail = await ref
            .read(paymentIntentsApiProvider)
            .detail(payment.id);
        if (!_active) return;
        final status = detail.paymentIntent.status;
        if (status == IntentStatus.paid) {
          setState(() {
            _paid = true;
            _closedMessage = null;
          });
        } else if (status == IntentStatus.awaitingPayment) {
          final qr = detail.qrData?.qrImageBase64;
          if ((_qr == null || _qr!.isEmpty) && qr != null && qr.isNotEmpty) {
            setState(() => _qr = qr);
          }
        } else {
          _timer?.cancel();
          setState(
            () => _closedMessage = status == IntentStatus.expired
                ? 'El QR venció. Vuelve a Mis monedas para generar otro.'
                : 'Este QR ya no admite pagos.',
          );
          return;
        }
      }
      if (_paid) {
        await ref.read(coinWalletProvider.notifier).load();
        if (!_active) return;
        final wallet = ref.read(coinWalletProvider).asData?.value;
        if (wallet != null) _complete(wallet.balance);
      }
    } on AppException catch (error) {
      // Algunas versiones del back solo permiten consultar pagos de pedidos.
      // El evento coins.credited sigue confirmando la recarga por su ID.
      if (error.statusCode == 403 || error.statusCode == 404) {
        _canReadIntent = false;
      }
    } catch (_) {
      // Una consulta fallida se reintenta sin crear otro QR.
    } finally {
      _polling = false;
    }
  }

  void _complete(int balance, {int? coins}) {
    if (!_active || ModalRoute.of(context)?.isCurrent != true) return;
    _finished = true;
    _timer?.cancel();
    ref.invalidate(coinHistoryProvider);
    unawaited(HapticFeedback.mediumImpact());
    Navigator.of(context).pop<CoinPaymentResult>((
      coins: coins ?? _payment?.coins ?? widget.package.totalCoins,
      balance: balance,
    ));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    final payment = _payment;
    final qr = _qr;
    final closedMessage = _closedMessage;
    return Scaffold(
      appBar: AppBar(title: const Text('Recargar con QR')),
      body: SafeArea(
        child: error != null
            ? ErrorState.fromError(error, onRetry: _start)
            : ListView(
                padding: const EdgeInsets.all(AppSpacing.margin),
                children: [
                  Text(
                    formatBs(payment?.totalAmount ?? widget.package.price),
                    style: AppTypography.priceHero,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (payment == null)
                    const Center(
                      child: SkeletonPulse(
                        child: SkeletonBox(width: 220, height: 220),
                      ),
                    )
                  else if (closedMessage != null)
                    Text(closedMessage, textAlign: TextAlign.center)
                  else ...[
                    Text(
                      AppEnv.useMock
                          ? 'Pago de demostración'
                          : 'Escanea el QR con la app de tu banco.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    if (!_paid) PaymentQrView(data: qr),
                    if (!_paid && qr != null && qr.isNotEmpty)
                      Center(
                        child: PaymentQrSaveButton(
                          data: qr,
                          name: 'jota-qr-${payment.id}',
                        ),
                      ),
                    const SizedBox(height: AppSpacing.md),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        _paid
                            ? 'Pago confirmado. Actualizando saldo…'
                            : 'Esperando el pago',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                    ),
                  ],
                ],
              ),
      ),
    );
  }
}
