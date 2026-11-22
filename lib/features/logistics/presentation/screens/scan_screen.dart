import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../../core/config/app_env.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/location/location_service.dart';
import '../../../../core/mock/v4/mock_v4.dart';
import '../../../../core/network/api_call.dart';
import '../../../../core/network/dto/dto.dart';
import '../../../../core/network/mappers/commerce_dto_mappers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/status_labels.dart';
import '../../../../core/v4/v4_providers.dart';
import '../../../../core/v4/v4_widgets.dart';
import '../../../../core/widgets/v4/zone_widgets.dart';

/// Escáner de traspasos (`POST /handoffs/scan`). Un solo endpoint: el
/// backend decide qué pasó según quién escanea y qué código es.
/// - Repartidor: etiqueta en la tienda (recojo), etiqueta en el depósito
///   (carga para reparto) o QR del comprador (entrega).
/// - Operador del depósito: etiqueta al llegar (recepción + estante).
/// Con cámara en el teléfono; también se puede escribir el código. En el
/// modo demo aparecen los códigos que se pueden probar.
class ScanScreen extends ConsumerStatefulWidget {
  const ScanScreen({super.key, this.warehouseId, this.title});
  final String? warehouseId;
  final String? title;

  @override
  ConsumerState<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends ConsumerState<ScanScreen> {
  final _manual = TextEditingController();
  MobileScannerController? _camera;
  bool _busy = false;
  HandoffScanResponseDto? _result;
  String? _error;
  String? _lastCode;
  DateTime _lastAt = DateTime(2000);

  bool get _hasCamera => !kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);

  @override
  void initState() {
    super.initState();
    if (_hasCamera) _camera = MobileScannerController(detectionSpeed: DetectionSpeed.noDuplicates, formats: const [BarcodeFormat.qrCode]);
  }

  @override
  void dispose() {
    _manual.dispose();
    _camera?.dispose();
    super.dispose();
  }

  Future<void> _scan(String raw) async {
    final code = raw.trim();
    if (code.isEmpty || _busy) return;
    // El mismo código dos veces seguidas en 3 s es la cámara repitiendo.
    if (code == _lastCode && DateTime.now().difference(_lastAt) < const Duration(seconds: 3)) return;
    _lastCode = code;
    _lastAt = DateTime.now();
    setState(() {
      _busy = true;
      _error = null;
    });
    // GPS opcional (prueba de dónde se hizo el traspaso); nunca bloquea.
    final here = AppEnv.useMock ? null : await LocationService.current().timeout(const Duration(seconds: 3), onTimeout: () => null);
    HandoffScanResponseDto? result;
    final error = await apiTry(() async {
      result = await ref.read(v4RepositoryProvider).scan(code, lat: here?.lat, lng: here?.lng, warehouseId: widget.warehouseId);
    });
    bumpV4(ref);
    if (error == null) syncAfterV4(ref);
    if (!mounted) return;
    HapticFeedback.heavyImpact();
    setState(() {
      _busy = false;
      _error = error;
      _result = result;
    });
    if (result != null) _manual.clear();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final demoCodes = AppEnv.useMock ? ref.read(mockV4Provider).scannableCodes() : const <({String code, String label})>[];
    ref.watch(v4RefreshProvider);
    return Scaffold(
      appBar: AppBar(title: Text(widget.title ?? 'Escanear QR')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.margin),
        children: [
          if (_camera != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.lg),
              child: SizedBox(
                height: 280,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    MobileScanner(
                      controller: _camera,
                      onDetect: (capture) {
                        final raw = capture.barcodes.isEmpty ? null : capture.barcodes.first.rawValue;
                        if (raw != null) _scan(raw);
                      },
                    ),
                    Center(
                      child: Container(
                        width: 200,
                        height: 200,
                        decoration: BoxDecoration(border: Border.all(color: Colors.white, width: 3), borderRadius: BorderRadius.circular(16)),
                      ),
                    ),
                    if (_busy) const ColoredBox(color: Colors.black38, child: Center(child: CircularProgressIndicator())),
                  ],
                ),
              ),
            )
          else
            const V4Notice(
              icon: Icons.no_photography_outlined,
              tone: V4Tone.neutral,
              text: 'La cámara se usa en el teléfono. Aquí puedes escribir o pegar el código.',
            ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _manual,
                  decoration: const InputDecoration(labelText: 'Código', hintText: 'JL-… o JD-…', prefixIcon: Icon(Icons.keyboard_alt_outlined)),
                  onSubmitted: _scan,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              FilledButton(onPressed: _busy ? null : () => _scan(_manual.text), child: const Text('Enviar')),
            ],
          ),
          if (_error != null) ...[
            const SizedBox(height: AppSpacing.md),
            V4Notice(tone: V4Tone.error, icon: Icons.error_outline, text: _error!),
          ],
          if (_result != null) ...[
            const SizedBox(height: AppSpacing.md),
            ScanResultCard(result: _result!),
          ],
          if (demoCodes.isNotEmpty) ...[
            const V4SectionTitle('Códigos para probar (demo)'),
            for (final c in demoCodes)
              Card(
                margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: ListTile(
                  dense: true,
                  leading: Icon(c.code.startsWith('JD-') ? Icons.person_pin_circle_outlined : Icons.qr_code_2),
                  title: Text(c.label, maxLines: 2, overflow: TextOverflow.ellipsis),
                  subtitle: Text(c.code, style: text.bodySmall?.copyWith(fontFamily: 'monospace')),
                  trailing: const Icon(Icons.play_arrow_rounded),
                  onTap: _busy ? null : () => _scan(c.code),
                ),
              ),
          ],
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }
}

/// Resultado de un escaneo, según `action`.
class ScanResultCard extends StatelessWidget {
  const ScanResultCard({super.key, required this.result});
  final HandoffScanResponseDto result;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final r = result;
    final zone = r.zone?.toDomain();
    final extra = switch (r.action) {
      HandoffAction.storePickup => r.stopDone == true || r.shipmentPickedUp == true
          ? 'Listo: recogiste todo en esta tienda.'
          : 'Faltan paquetes de esta tienda: escanéalos también.',
      HandoffAction.warehouseReceived => r.shipmentConsolidated == true
          ? 'El envío ya está completo en el depósito.'
          : 'Faltan paquetes de este envío; guárdalo en el estante indicado.',
      HandoffAction.loadedForDelivery => r.shipmentLoaded == true ? 'Envío completo cargado: ya está en camino.' : 'Faltan paquetes de este envío por cargar.',
      HandoffAction.delivered => r.confirmationDeadline == null
          ? 'Entregado.'
          : 'Entregado. El pago se libera a la tienda el ${formatDateTime(r.confirmationDeadline!.toLocal())} si no hay reclamos.',
    };
    return V4Card(
      color: AppColors.successLight,
      borderColor: AppColors.successDark,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.check_circle, color: AppColors.successDark),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: Text(r.action.label, style: text.titleMedium?.copyWith(color: AppColors.successDark))),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(r.message, style: text.bodyMedium),
          Text(extra, style: text.bodySmall?.copyWith(color: AppColors.textSecondary)),
          if (r.shelfCode != null) ...[
            const SizedBox(height: AppSpacing.md),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: zone == null ? AppColors.secondary : Color(zone.colorValue),
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Column(
                children: [
                  Text('ESTANTE', style: TextStyle(color: zone == null ? Colors.white : Color(zone.textColorValue), fontSize: 12, letterSpacing: 2)),
                  Text(
                    r.shelfCode!,
                    style: TextStyle(color: zone == null ? Colors.white : Color(zone.textColorValue), fontSize: 28, fontWeight: FontWeight.w900),
                  ),
                ],
              ),
            ),
          ],
          if (zone != null && r.shelfCode == null) ...[
            const SizedBox(height: AppSpacing.sm),
            ZoneChip(zone: zone),
          ],
          if (r.orderId != null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Text('Pedido ${formatOrderCode(r.orderId!)}', style: text.bodySmall?.copyWith(color: AppColors.textTertiary)),
            ),
        ],
      ),
    );
  }
}
