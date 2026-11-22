import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:jota_store/core/config/app_env.dart';
import 'package:jota_store/core/mock/fixtures/lives_fixtures.dart';
import 'package:jota_store/core/network/dto/lives.dart';
import 'package:jota_store/core/theme/app_spacing.dart';

import 'admin_lives_data.dart';
import 'admin_lives_widgets.dart';

const _integerKeyboard = TextInputType.number;
const _decimalKeyboard = TextInputType.numberWithOptions(decimal: true);

class AdminCoinValueEditor extends ConsumerStatefulWidget {
  const AdminCoinValueEditor({super.key, required this.value});

  final double value;

  @override
  ConsumerState<AdminCoinValueEditor> createState() => _CoinValueState();
}

class _CoinValueState extends AdminEditorState<AdminCoinValueEditor> {
  late final _value = field(formatAdminNumber(widget.value, decimals: 4));

  Future<void> _save() => submit(() async {
    await ref
        .read(adminLivesDataProvider)
        .setCoinValue(
          CoinValueDto(coinValueBs: adminDecimal(_value.text.trim())!),
        );
    return 'Valor de la moneda actualizado.';
  });

  @override
  Widget build(BuildContext context) {
    final raw = _value.text.trim();
    final value = validateAdminDecimal(raw, 0.0001, 4, max: 1000) == null
        ? adminDecimal(raw)
        : null;
    return editor('Valor de la moneda', [
      AdminField(
        'Valor en Bs por moneda',
        _value,
        keyboardType: _decimalKeyboard,
        validator: (v) => validateAdminDecimal(v, 0.0001, 4, max: 1000),
        onChanged: (_) => setState(() {}),
      ),
      if (value != null) ...[
        Text(
          '100 monedas = ${formatAdminBs(value * 100)}',
          style: adminAmountStyle(context),
        ),
        const SizedBox(height: AppSpacing.lg),
      ],
    ], _save);
  }
}

class AdminCoinPackageEditor extends ConsumerStatefulWidget {
  const AdminCoinPackageEditor({super.key, this.package});

  final CoinPackageDto? package;

  @override
  ConsumerState<AdminCoinPackageEditor> createState() => _CoinPackageState();
}

class _CoinPackageState extends AdminEditorState<AdminCoinPackageEditor> {
  late final _name = field(widget.package?.name);
  late final _coins = field(widget.package?.coins);
  late final _bonus = field(widget.package?.bonusCoins ?? 0);
  late final _price = field(
    widget.package == null ? null : formatAdminNumber(widget.package!.price),
  );
  late final _order = field(widget.package?.sortOrder ?? 0);
  late bool _active = widget.package?.isActive ?? true;

  Future<void> _save() => submit(() async {
    final body = UpsertCoinPackageDto(
      name: _name.text.trim(),
      coins: int.parse(_coins.text.trim(), radix: 10),
      bonusCoins: int.parse(_bonus.text.trim(), radix: 10),
      price: adminDecimal(_price.text.trim())!,
      sortOrder: int.parse(_order.text.trim(), radix: 10),
      isActive: _active,
    );
    await ref
        .read(adminLivesDataProvider)
        .savePackage(widget.package?.id, body);
    return widget.package == null ? 'Paquete creado.' : 'Paquete actualizado.';
  });

  @override
  Widget build(BuildContext context) =>
      editor(widget.package == null ? 'Crear paquete' : 'Editar paquete', [
        AdminField('Nombre', _name, validator: (v) => adminText(v, 40)),
        AdminField(
          'Monedas',
          _coins,
          validator: (v) => adminInt(v, 1, 10000000),
          keyboardType: _integerKeyboard,
        ),
        AdminField(
          'Monedas de bono',
          _bonus,
          validator: (v) => adminInt(v, 0),
          keyboardType: _integerKeyboard,
        ),
        AdminField(
          'Precio en Bs',
          _price,
          validator: (v) => validateAdminDecimal(v, 1, 2, max: 99999999.99),
          keyboardType: _decimalKeyboard,
        ),
        AdminField(
          'Orden',
          _order,
          validator: (v) => adminInt(v, 0),
          keyboardType: _integerKeyboard,
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Activo'),
          value: _active,
          onChanged: saving ? null : (value) => setState(() => _active = value),
        ),
      ], _save);
}

class AdminCoinAdjustmentEditor extends ConsumerStatefulWidget {
  const AdminCoinAdjustmentEditor({super.key});

  @override
  ConsumerState<AdminCoinAdjustmentEditor> createState() =>
      _CoinAdjustmentState();
}

class _CoinAdjustmentState extends AdminEditorState<AdminCoinAdjustmentEditor> {
  late final _user = field(
    AppEnv.useMock ? LivesFixtures.adminDemoUserId : null,
  );
  late final _coins = field();
  late final _note = field();
  static final _uuid = RegExp(
    r'^(?:[\da-f]{8}-[\da-f]{4}-[1-8][\da-f]{3}-[89ab][\da-f]{3}-[\da-f]{12}|00000000-0000-0000-0000-000000000000|ffffffff-ffff-ffff-ffff-ffffffffffff)$',
    caseSensitive: false,
  );

  Future<void> _save() => submit(() async {
    final body = AdjustCoinsDto(
      userId: _user.text.trim(),
      coins: int.parse(_coins.text.trim(), radix: 10),
      note: _note.text.trim(),
    );
    final effect = body.coins > 0 ? 'Se sumarán' : 'Se restarán';
    final confirmed = await confirmAdminLiveAction(
      context,
      title: '¿Aplicar ajuste?',
      message:
          '$effect ${body.coins.abs()} monedas al saldo del usuario ${body.userId}.\n\nMotivo: ${body.note}',
      action: 'Aplicar ajuste',
      destructive: body.coins < 0,
    );
    if (!confirmed || !mounted) return null;
    final result = await ref.read(adminLivesDataProvider).adjust(body);
    return 'Ajuste aplicado. Nuevo saldo: ${result.balance} monedas.';
  });

  @override
  Widget build(BuildContext context) => editor(
    'Ajustar saldo',
    [
      AdminField(
        'ID del usuario (UUID)',
        _user,
        validator: (v) => _uuid.hasMatch(v) ? null : 'Ingresa un UUID válido.',
      ),
      AdminField(
        'Cantidad de monedas (+ o -)',
        _coins,
        keyboardType: const TextInputType.numberWithOptions(signed: true),
        validator: (v) => int.tryParse(v, radix: 10) == 0
            ? 'Ingresa una cantidad distinta de cero.'
            : adminInt(v, -10000000, 10000000),
      ),
      AdminField('Motivo', _note, validator: (v) => adminText(v, 200)),
    ],
    _save,
    button: 'Revisar ajuste',
  );
}
