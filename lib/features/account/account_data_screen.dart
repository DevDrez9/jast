import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/auth/auth_provider.dart';
import '../../core/auth/auth_state.dart';
import '../../core/providers/devices_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/primary_button.dart';

/// Mis datos (confianza, diales 2/2/5).
/// - Nombre visible: `PATCH /users/me { displayName }`. Es lo que ven las
///   tiendas en el chat, las reseñas y los pedidos.
/// - Correo: solo lectura, no se puede cambiar.
/// - Celular: «Cambiar» con contraseña actual + código
///   (`POST /users/me/contact-change`).
/// - Contraseña: `POST /auth/change-password`.
class AccountDataScreen extends ConsumerStatefulWidget {
  const AccountDataScreen({super.key});

  @override
  ConsumerState<AccountDataScreen> createState() => _AccountDataScreenState();
}

class _AccountDataScreenState extends ConsumerState<AccountDataScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  bool _saving = false;
  bool _cancelling = false;

  @override
  void initState() {
    super.initState();
    final auth = ref.read(authProvider);
    _name = TextEditingController(text: auth is AuthAuthenticated ? auth.name : '');
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    final error = await ref.read(authProvider.notifier).updateDisplayName(_name.text);
    if (!mounted) return;
    setState(() => _saving = false);
    if (error == null) HapticFeedback.lightImpact();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(error ?? 'Guardamos tu nombre')));
  }

  Future<void> _cancelChange() async {
    if (_cancelling) return;
    setState(() => _cancelling = true);
    final error = await ref.read(authProvider.notifier).cancelContactChange();
    if (!mounted) return;
    setState(() => _cancelling = false);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(error ?? 'Cancelamos el cambio')));
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final user = auth is AuthAuthenticated ? auth : null;
    final devices = ref.watch(devicesProvider);
    final textTheme = Theme.of(context).textTheme;
    final pending = ref.watch(pendingContactChangeProvider);
    final actionStyle = OutlinedButton.styleFrom(
      minimumSize: const Size(48, 48),
    );

    List<Widget> contact(IconData icon, String label, String value, {required bool phone}) {
      final pendingValue = pending != null && pending.isPhone == phone
          ? (phone ? formatBoPhone(pending.value) : pending.value)
          : null;
      return [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(icon, color: AppColors.textTertiary),
          title: Text(label, style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary)),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value.isEmpty ? 'Sin dato' : value, style: textTheme.bodyLarge),
              if (pendingValue != null)
                Text('Cambio pendiente a $pendingValue', style: textTheme.bodySmall),
            ],
          ),
          trailing: phone
              ? OutlinedButton(
                  style: actionStyle,
                  onPressed: user == null || _cancelling
                      ? null
                      : () => context.push('/account/contact'),
                  child: const Text('Cambiar'),
                )
              : null,
        ),
        if (pendingValue != null)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: _cancelling ? null : _cancelChange,
              child: Text(_cancelling ? 'Cancelando…' : 'Cancelar cambio'),
            ),
          ),
      ];
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Mis datos')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.margin),
          children: [
            Text('Nombre visible', style: textTheme.labelLarge),
            const SizedBox(height: AppSpacing.sm),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              maxLength: 60,
              decoration: const InputDecoration(hintText: 'Ej. Daniela Rojas'),
              validator: (v) => validateDisplayName(v, required: true),
            ),
            Text(
              'Lo ven las tiendas en el chat, en tus pedidos y en tus reseñas. Tu correo y tu celular no se muestran.',
              style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
            ),
            const SizedBox(height: AppSpacing.lg),
            PrimaryButton(text: 'Guardar nombre', isLoading: _saving, onPressed: _saving ? null : _save),
            const SizedBox(height: AppSpacing.xl),
            const Divider(),
            ...contact(Icons.mail_outline, 'Correo', user?.email ?? '', phone: false),
            const Divider(),
            ...contact(Icons.smartphone_outlined, 'Celular', formatBoPhone(user?.phone), phone: true),
            Text(
              'El correo no se puede cambiar. Para cambiar el celular te pedimos tu contraseña y un código. Es con el que inicias sesión; al cambiarlo se cierra la sesión en tus otros teléfonos.',
              style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
            ),
            const SizedBox(height: AppSpacing.md),
            const Divider(),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.lock_outline),
              title: Text('Cambiar contraseña', style: textTheme.labelLarge),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/account/password'),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.notifications_active_outlined),
              title: Text('Notificaciones en este teléfono', style: textTheme.labelLarge),
              subtitle: Text(
                devices.isEmpty
                    ? 'Sin registrar'
                    : 'Registrado (${devices.map((d) => d.platform.label).toSet().join(', ')})',
                style: textTheme.bodySmall,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
