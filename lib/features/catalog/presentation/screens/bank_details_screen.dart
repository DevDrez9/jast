import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/auth/auth_provider.dart';
import '../../../../core/providers/store_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/empty_state.dart';
import '../models/catalog_models.dart';

/// Cuenta donde JOTA libera los pagos en custodia de la tienda. El backend
/// guarda **una sola** cuenta: `PATCH /stores/bank-details` la crea o la
/// reemplaza y no hay endpoint para borrarla. Es requisito para publicar.
class BankDetailsScreen extends ConsumerWidget {
  const BankDetailsScreen({super.key});

  Future<void> _openForm(BuildContext context, WidgetRef ref, [BankDetail? detail]) async {
    final result = await showModalBottomSheet<BankDetail>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _BankForm(detail: detail),
    );
    if (result != null) {
      final error = await ref.read(bankDetailsProvider.notifier).save(result);
      if (error == null) await ref.read(authProvider.notifier).refreshMe();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error ?? (detail == null ? 'Cuenta guardada' : 'Cuenta reemplazada'))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accounts = ref.watch(bankDetailsProvider);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Datos bancarios')),

      body: accounts.isEmpty
          ? EmptyState(
              icon: Icons.account_balance_outlined,
              title: 'Sin cuenta bancaria',
              message: 'Configura la cuenta donde recibirás el dinero de tus ventas. Es obligatoria para publicar productos.',
              actionText: 'Configurar cuenta',
              onAction: () => _openForm(context, ref),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(AppSpacing.margin, AppSpacing.margin, AppSpacing.margin, 120),
              itemCount: accounts.length,
              separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.md),
              itemBuilder: (context, i) {
                final d = accounts[i];
                return Container(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.xs, AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.account_balance_outlined, color: AppColors.textTertiary),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(d.bankName, style: textTheme.labelLarge),
                            Text(d.maskedAccountNumber, style: AppTypography.mono),
                            if (d.bankCode.isNotEmpty)
                              Text(
                                'Código de banco ${d.bankCode}',
                                style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                              ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () => _openForm(context, ref, d),
                        child: const Text('Cambiar'),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}

class _BankForm extends StatefulWidget {
  const _BankForm({this.detail});
  final BankDetail? detail;

  @override
  State<_BankForm> createState() => _BankFormState();
}

/// UpdateBankDetailsDto: `bankName`, `bankCode`, `accountNumber` y
/// `bankAccount` (hoy se envía el mismo número de cuenta; confirmar con
/// backend si debe ser otro dato).
class _BankFormState extends State<_BankForm> {
  static const _banks = [
    'Banco Nacional de Bolivia (BNB)',
    'Banco de Crédito de Bolivia (BCP)',
    'Banco Unión',
    'Banco Mercantil Santa Cruz',
    'Banco Ganadero',
    'Banco Económico',
    'Banco Sol',
  ];

  final _formKey = GlobalKey<FormState>();
  late String _bank = _banks.contains(widget.detail?.bankName) ? widget.detail!.bankName : _banks.first;
  late final _code = TextEditingController(text: widget.detail?.bankCode ?? '');
  final _number = TextEditingController(); // la guardada viene enmascarada: se escribe de nuevo

  @override
  void dispose() {
    _code.dispose();
    _number.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.margin,
        0,
        AppSpacing.margin,
        MediaQuery.viewInsetsOf(context).bottom + AppSpacing.margin,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.detail == null ? 'Cuenta bancaria' : 'Reemplazar cuenta',
                style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: AppSpacing.lg),
            DropdownButtonFormField<String>(
              initialValue: _bank,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Banco'),
              items: [for (final b in _banks) DropdownMenuItem(value: b, child: Text(b))],
              onChanged: (v) => setState(() => _bank = v ?? _bank),
            ),
            const SizedBox(height: AppSpacing.md),
            TextFormField(
              controller: _code,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(labelText: 'Código del banco', helperText: 'Código para transferencias interbancarias'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Requerido' : null,
            ),
            const SizedBox(height: AppSpacing.md),
            TextFormField(
              controller: _number,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(labelText: 'Número de cuenta'),
              validator: (v) => (v == null || v.length < 8) ? 'Mínimo 8 dígitos' : null,
            ),
            const SizedBox(height: AppSpacing.xl),
            ElevatedButton(
              onPressed: () {
                if (!(_formKey.currentState?.validate() ?? false)) return;
                Navigator.of(context).pop(
                  BankDetail(
                    bankName: _bank,
                    bankCode: _code.text.trim(),
                    accountNumber: _number.text.trim(),
                  ),
                );
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
  }
}
