import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/providers/logistics_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/jota_pressable.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/status_badge.dart';
import '../../core/v4/v4_providers.dart';
import '../../core/widgets/v4/jota_map.dart';
import '../../core/widgets/v4/zone_widgets.dart';

/// Mis direcciones de entrega (`/users/me/addresses`, máx. 10). Con
/// [selectMode] se usa desde el checkout: tocar una la elige y vuelve.
class AddressesScreen extends ConsumerWidget {
  const AddressesScreen({super.key, this.selectMode = false, this.selectedId});

  final bool selectMode;
  final String? selectedId;

  /// [draft]: lo que el usuario ya había escrito (si el back lo rechazó, el
  /// formulario se vuelve a abrir con sus datos en vez de perderlos).
  static Future<void> openForm(BuildContext context, WidgetRef ref, [Address? address, Address? draft]) async {
    final result = await showModalBottomSheet<Address>(
      context: context,
      isScrollControlled: true,
      sheetAnimationStyle: AppMotion.sheetStyle,
      builder: (_) => AddressForm(address: address, draft: draft),
    );
    if (result == null || !context.mounted) return;
    final notifier = ref.read(addressesProvider.notifier);
    final error = address == null ? await notifier.add(result) : await notifier.update(result);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(error ?? (address == null ? 'Dirección guardada' : 'Dirección actualizada'))),
    );
    if (error != null) await openForm(context, ref, address, result);
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, Address a) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Eliminar esta dirección?'),
        content: Text(a.oneLine),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancelar')),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.errorDark),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final error = await ref.read(addressesProvider.notifier).remove(a.id);
    if (error != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(addressesProvider);
    final textTheme = Theme.of(context).textTheme;
    final full = list.length >= kMaxAddresses;

    return Scaffold(
      appBar: AppBar(title: Text(selectMode ? 'Elige la dirección' : 'Mis direcciones')),
      body: list.isEmpty
          ? EmptyState(
              icon: Icons.location_on_outlined,
              title: 'Aún no tienes direcciones',
              message: 'Elige tu zona y marca en el mapa dónde quieres recibir tus pedidos.',
              actionText: 'Agregar dirección',
              onAction: () => openForm(context, ref),
            )
          : ListView(
              padding: const EdgeInsets.all(AppSpacing.margin),
              children: [
                for (final a in list) ...[
                  JotaPressable(
                    onTap: selectMode && !a.needsUpdate ? () => context.pop(a.id) : () => openForm(context, ref, a),
                    semanticLabel: a.title,
                    child: Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                        border: Border.all(
                          color: selectMode && a.id == selectedId ? AppColors.primary : AppColors.border,
                          width: selectMode && a.id == selectedId ? 1.5 : 1,
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            selectMode
                                ? (a.id == selectedId ? Icons.radio_button_checked : Icons.radio_button_off)
                                : Icons.location_on_outlined,
                            color: selectMode && a.id == selectedId ? AppColors.primary : AppColors.textTertiary,
                            size: 20,
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(child: Text(a.title, style: textTheme.labelLarge, overflow: TextOverflow.ellipsis)),
                                    if (a.isDefault) ...[
                                      const SizedBox(width: AppSpacing.sm),
                                      const StatusBadge(text: 'Predeterminada', type: BadgeType.info),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 4),
                                if (a.zone != null) ZoneChip(zone: a.zone!, dense: true),
                                const SizedBox(height: 2),
                                Text(a.oneLine, style: textTheme.bodySmall),
                                Text(
                                  [formatBoPhone(a.phone), if (a.reception != null) 'Recibe ${a.reception!.label}'].join(' · '),
                                  style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                                ),
                                if (a.needsUpdate)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: StatusBadge(text: 'Actualízala: falta zona o pin', type: BadgeType.warning, icon: Icons.edit_location_alt_outlined),
                                  ),
                              ],
                            ),
                          ),
                          if (!selectMode)
                            PopupMenuButton<String>(
                              tooltip: 'Opciones',
                              onSelected: (v) {
                                switch (v) {
                                  case 'edit':
                                    openForm(context, ref, a);
                                  case 'default':
                                    HapticFeedback.selectionClick();
                                    ref.read(addressesProvider.notifier).setDefault(a.id);
                                  case 'delete':
                                    _delete(context, ref, a);
                                }
                              },
                              itemBuilder: (_) => [
                                const PopupMenuItem(value: 'edit', child: Text('Editar')),
                                if (!a.isDefault) const PopupMenuItem(value: 'default', child: Text('Usar como predeterminada')),
                                const PopupMenuItem(value: 'delete', child: Text('Eliminar')),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                Text(
                  '${list.length} de $kMaxAddresses direcciones',
                  style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
      bottomNavigationBar: list.isEmpty
          ? null
          : SafeArea(
              minimum: const EdgeInsets.all(AppSpacing.margin),
              child: OutlinedButton.icon(
                onPressed: full ? null : () => openForm(context, ref),
                icon: const Icon(Icons.add_location_alt_outlined),
                label: Text(full ? 'Llegaste al máximo de direcciones' : 'Agregar dirección'),
              ),
            ),
    );
  }
}

/// Formulario de dirección v4 (CreateAddressDto / UpdateAddressDto): zona
/// de reparto + pin en el mapa + referencia corta + horario opcional. Ya no
/// hay calle escrita: el repartidor llega al pin.
class AddressForm extends ConsumerStatefulWidget {
  const AddressForm({super.key, this.address, this.draft});
  final Address? address;

  /// Datos para precargar (reintento tras un error del back).
  final Address? draft;

  @override
  ConsumerState<AddressForm> createState() => _AddressFormState();
}

class _AddressFormState extends ConsumerState<AddressForm> {
  final _formKey = GlobalKey<FormState>();
  late final Address? _src = widget.draft ?? widget.address;
  late final _label = TextEditingController(text: _src?.label ?? '');
  late final _reference = TextEditingController(text: _src?.reference ?? '');
  late final _phone = TextEditingController(text: _src?.phone ?? '+591 ');
  late DeliveryZone? _zone = _src?.zone;
  late GeoPoint? _pin = _src?.pin;
  late ReceptionWindow? _reception = _src?.reception;
  late bool _isDefault = _src?.isDefault ?? false;
  bool _tried = false;

  @override
  void dispose() {
    _label.dispose();
    _reference.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _tried = true);
    final formOk = _formKey.currentState?.validate() ?? false;
    if (!formOk || _zone == null || _pin == null || _reception?.error != null) {
      HapticFeedback.mediumImpact();
      return;
    }
    final zone = _zone!;
    // El pin lejos de la zona elegida manda al repartidor al lugar
    // equivocado (prueba 30-10: zona Obrajes con el pin en Casco Viejo).
    final center = ZoneCenters.known(zone);
    if (center != null && _pin!.distanceTo(center) > 3500) {
      final keep = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('El punto está lejos de la zona'),
          content: Text('Elegiste ${zone.name}, pero el pin queda a ${(_pin!.distanceTo(center) / 1000).toStringAsFixed(1).replaceAll('.', ',')} km. '
              'El repartidor irá al punto del mapa.'),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Corregir')),
            TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Guardar igual')),
          ],
        ),
      );
      if (keep != true || !mounted) return;
    }
    Navigator.of(context).pop(Address(
      id: widget.address?.id ?? '',
      label: _label.text.trim().isEmpty ? null : _label.text.trim(),
      department: zone.department,
      city: zone.city,
      zone: zone,
      reference: _reference.text.trim().isEmpty ? null : _reference.text.trim(),
      phone: normalizeBoPhone(_phone.text),
      lat: _pin!.lat,
      lng: _pin!.lng,
      receptionFrom: _reception?.from,
      receptionTo: _reception?.to,
      isDefault: _isDefault,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final zone = _zone;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.margin),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(widget.address == null ? 'Nueva dirección' : 'Editar dirección', style: textTheme.headlineSmall),
                if (widget.address?.needsUpdate ?? false) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(color: AppColors.warningLight, borderRadius: BorderRadius.circular(AppRadius.md)),
                    child: Text(
                      'Esta dirección es de antes: elige su zona y marca el punto en el mapa para poder usarla.',
                      style: textTheme.bodyMedium?.copyWith(color: AppColors.warningDark),
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                TextFormField(
                  controller: _label,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(labelText: 'Nombre (opcional)', hintText: 'Ej. Casa, Oficina'),
                ),
                const SizedBox(height: AppSpacing.lg),
                ZonePicker(
                  value: zone,
                  errorText: _tried && zone == null ? 'Elige la zona' : null,
                  onChanged: (z) => setState(() {
                    // Si cambia de ciudad, el pin anterior ya no sirve.
                    if (_zone != null && _zone!.city != z.city) _pin = null;
                    _zone = z;
                  }),
                ),
                const SizedBox(height: AppSpacing.lg),
                MapPinField(
                  value: _pin,
                  fallbackCenter: zone == null ? const GeoPoint(-16.5000, -68.1300) : zoneCenterOf(ref, zone),
                  errorText: _tried && _pin == null ? 'Marca el punto de entrega' : null,
                  onChanged: (p) => setState(() => _pin = p),
                ),
                const SizedBox(height: AppSpacing.lg),
                TextFormField(
                  controller: _reference,
                  maxLength: 150,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(labelText: 'Referencia (opcional)', hintText: 'Ej. portón negro, frente a la farmacia'),
                ),
                TextFormField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Celular de contacto'),
                  validator: (v) => (v == null || v.replaceAll(RegExp(r'[^0-9]'), '').length < 8) ? 'Ingresa un celular válido' : null,
                ),
                const SizedBox(height: AppSpacing.sm),
                ReceptionWindowInput(value: _reception, onChanged: (w) => setState(() => _reception = w)),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _isDefault,
                  onChanged: (v) => setState(() => _isDefault = v),
                  title: Text('Usar como predeterminada', style: textTheme.labelLarge),
                ),
                const SizedBox(height: AppSpacing.md),
                PrimaryButton(text: 'Guardar dirección', onPressed: _save),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
