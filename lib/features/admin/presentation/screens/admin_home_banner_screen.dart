import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/config/app_env.dart';
import '../../../../core/network/api_call.dart';
import '../../../../core/network/dto/home_banner.dart';
import '../../../../core/network/storage_repository.dart';
import '../../../../core/providers/home_banner_provider.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_state.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/secondary_button.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../catalog/presentation/screens/store_banner_crop_screen.dart';
import '../../../catalog/presentation/widgets/home_banner_view.dart';

final homeBannerImagePickerProvider =
    Provider<Future<Uint8List?> Function(BuildContext)>((ref) => _pickBanner);

Future<Uint8List?> _pickBanner(BuildContext context) async {
  final file = await pickPhoto();
  if (file == null || !context.mounted) return null;
  final bytes = await file.readAsBytes();
  final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
  final double ratio;
  try {
    final descriptor = await ui.ImageDescriptor.encoded(buffer);
    try {
      ratio = descriptor.width / descriptor.height;
    } finally {
      descriptor.dispose();
    }
  } finally {
    buffer.dispose();
  }
  if (!context.mounted) return null;
  return Navigator.of(context).push<Uint8List>(
    MaterialPageRoute(
      builder: (_) => StoreBannerCropScreen(
        bytes: bytes,
        imageRatio: ratio,
        aspectRatio: homeBannerAspectRatio,
      ),
    ),
  );
}

class AdminHomeBannerScreen extends ConsumerStatefulWidget {
  const AdminHomeBannerScreen({super.key});

  @override
  ConsumerState<AdminHomeBannerScreen> createState() =>
      _AdminHomeBannerScreenState();
}

class _AdminHomeBannerScreenState extends ConsumerState<AdminHomeBannerScreen> {
  Uint8List? _image;
  String? _uploadedUrl;
  String? _error;
  int? _durationHours = 24;
  bool _busy = false;
  bool _publishing = false;

  Future<void> _chooseImage() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final image = await ref.read(homeBannerImagePickerProvider)(context);
      if (image == null || !mounted) return;
      setState(() {
        _image = image;
        _uploadedUrl = null;
      });
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'No pudimos abrir la imagen. Elige otra.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _publish() async {
    final image = _image;
    final duration = _durationHours;
    if (image == null || duration == null || _busy) return;
    final repository = ref.read(homeBannerRepositoryProvider);
    await _save(
      () async {
        final url = _uploadedUrl ?? (AppEnv.useMock
            ? 'data:image/png;base64,${base64Encode(image)}'
            : await ref.read(storageRepositoryProvider).upload(
                XFile.fromData(image, name: 'banner.png', mimeType: 'image/png'),
                UploadContext.categories,
              ));
        if (url.trim().isEmpty) {
          throw const FormatException('Falta la URL de la imagen');
        }
        _uploadedUrl = url;
        await repository.publish(url, duration);
        if (mounted) {
          setState(() {
            _image = null;
            _uploadedUrl = null;
            _durationHours = 24;
          });
        }
      },
      'Banner publicado.',
      publishing: true,
    );
  }

  Future<void> _changeDuration() async {
    int? hours = 24;
    final duration = await showDialog<int>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (_, setDialogState) => AlertDialog(
          title: const Text('Cambiar duración'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('El tiempo empezará a contar de nuevo.'),
                const SizedBox(height: AppSpacing.md),
                _DurationPicker(
                  onChanged: (value) => setDialogState(() => hours = value),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              style: _dialogButtonStyle,
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancelar'),
            ),
            TextButton(
              style: _dialogButtonStyle,
              onPressed: hours == null
                  ? null
                  : () => Navigator.pop(dialogContext, hours),
              child: const Text('Guardar duración'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || duration == null) return;
    final repository = ref.read(homeBannerRepositoryProvider);
    await _save(() => repository.changeDuration(duration), 'Duración actualizada.');
  }

  Future<void> _remove() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('¿Quitar el banner?'),
        content: const Text('El anuncio dejará de verse en el inicio.'),
        actions: [
          TextButton(
            style: _dialogButtonStyle,
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancelar'),
          ),
          TextButton(
            style: _dialogButtonStyle,
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              'Quitar',
              style: TextStyle(color: Theme.of(dialogContext).colorScheme.error),
            ),
          ),
        ],
      ),
    );
    if (!mounted || confirm != true) return;
    final repository = ref.read(homeBannerRepositoryProvider);
    await _save(repository.remove, 'Banner quitado.');
  }

  Future<void> _save(
    Future<void> Function() action,
    String success, {
    bool publishing = false,
  }) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _publishing = publishing;
      _error = null;
    });
    try {
      await action();
      if (!mounted) return;
      ref.invalidate(adminHomeBannerProvider);
      ref.invalidate(homeBannerProvider);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(success)));
    } catch (error) {
      if (mounted) {
        setState(() => _error = error is FormatException
            ? 'No recibimos la dirección de la imagen. Inténtalo de nuevo.'
            : apiErrorText(error));
      }
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _publishing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(adminHomeBannerProvider);
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        appBar: AppBar(title: const Text('Banner del inicio')),
        body: state.when(
          skipLoadingOnRefresh: false,
          loading: () => const Padding(
            padding: EdgeInsets.all(AppSpacing.margin),
            child: SkeletonPulse(child: _BannerPlaceholder()),
          ),
          error: (error, _) => ErrorState.fromError(
            error,
            onRetry: () => ref.invalidate(adminHomeBannerProvider),
          ),
          data: _content,
        ),
      ),
    );
  }

  Widget _content(AdminHomeBanner? banner) {
    final image = _image;
    final error = _error;
    if (banner == null && image == null) {
      return EmptyState(
        title: 'Aún no hay un banner',
        message: error ?? 'Elige una imagen para mostrarla en el inicio.',
        icon: Icons.image_outlined,
        actionText: 'Elegir imagen',
        onAction: _busy ? null : _chooseImage,
      );
    }

    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.margin),
      children: [
        if (banner != null) ...[
          HomeBannerArtwork(
            imageUrl: banner.imageUrl,
            semanticLabel: 'Vista previa del banner actual',
            loading: const _BannerPlaceholder(),
            failure: const _BannerPlaceholder(failed: true),
          ),
          const SizedBox(height: AppSpacing.sm),
          _RemainingTime(
            key: ValueKey((banner.endsAt, banner.isActive)),
            banner: banner,
          ),
          const SizedBox(height: AppSpacing.md),
          SecondaryButton(
            text: 'Cambiar duración',
            onPressed: _busy ? null : _changeDuration,
          ),
          const SizedBox(height: AppSpacing.sm),
          SecondaryButton(text: 'Quitar banner', onPressed: _busy ? null : _remove),
          const SizedBox(height: AppSpacing.xl),
        ],
        if (image != null) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            child: AspectRatio(
              aspectRatio: homeBannerAspectRatio,
              child: Image.memory(image, fit: BoxFit.cover, semanticLabel: 'Imagen elegida'),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        SecondaryButton(
          text: image != null ? 'Cambiar imagen' : 'Elegir otra imagen',
          icon: Icons.photo_library_outlined,
          onPressed: _busy ? null : _chooseImage,
        ),
        if (image != null) ...[
          const SizedBox(height: AppSpacing.lg),
          Text('Duración', style: theme.textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          _DurationPicker(
            enabled: !_busy,
            onChanged: (hours) => setState(() => _durationHours = hours),
          ),
          const SizedBox(height: AppSpacing.lg),
          PrimaryButton(
            text: 'Publicar',
            isLoading: _publishing,
            onPressed: !_busy && _durationHours != null ? _publish : null,
          ),
        ],
        if (error != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Semantics(
            liveRegion: true,
            child: Text(error, style: TextStyle(color: theme.colorScheme.error)),
          ),
        ],
      ],
    );
  }
}

final _dialogButtonStyle = TextButton.styleFrom(minimumSize: const Size(48, 48));

class _DurationPicker extends StatefulWidget {
  const _DurationPicker({required this.onChanged, this.enabled = true});

  final ValueChanged<int?> onChanged;
  final bool enabled;

  @override
  State<_DurationPicker> createState() => _DurationPickerState();
}

class _DurationPickerState extends State<_DurationPicker> {
  static const _presets = [1, 3, 7, 15, 30];
  final _amount = TextEditingController();
  int? _presetDays = 1;
  bool _inDays = true;

  int? get _hours {
    final preset = _presetDays;
    if (preset != null) return preset * 24;
    final amount = int.tryParse(_amount.text);
    final factor = _inDays ? 24 : 1;
    if (amount == null || amount < 1 || amount > maxHomeBannerDurationHours ~/ factor) {
      return null;
    }
    return amount * factor;
  }

  void _select(int? days) {
    setState(() => _presetDays = days);
    widget.onChanged(_hours);
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Wrap(
        spacing: AppSpacing.sm,
        children: [
          for (final days in _presets)
            _chip(days == 1 ? '1 día' : '$days días', days),
          _chip('Otra', null),
        ],
      ),
      if (_presetDays == null) ...[
        const SizedBox(height: AppSpacing.sm),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextField(
                controller: _amount,
                enabled: widget.enabled,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(labelText: 'Cantidad'),
                onChanged: (_) {
                  setState(() {});
                  widget.onChanged(_hours);
                },
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: DropdownButtonFormField<bool>(
                initialValue: _inDays,
                decoration: const InputDecoration(labelText: 'Unidad'),
                items: const [
                  DropdownMenuItem(value: true, child: Text('Días')),
                  DropdownMenuItem(value: false, child: Text('Horas')),
                ],
                onChanged: !widget.enabled ? null : (value) {
                  if (value == null) return;
                  setState(() => _inDays = value);
                  widget.onChanged(_hours);
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          _inDays ? 'De 1 a 90 días.' : 'De 1 a 2160 horas.',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: _amount.text.isNotEmpty && _hours == null
                ? Theme.of(context).colorScheme.error
                : null,
          ),
        ),
      ],
    ],
  );

  Widget _chip(String text, int? days) => ChoiceChip(
    label: Text(text),
    selected: _presetDays == days,
    onSelected: widget.enabled ? (_) => _select(days) : null,
    visualDensity: VisualDensity.standard,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    shape: const StadiumBorder(),
  );
}

class _BannerPlaceholder extends StatelessWidget {
  const _BannerPlaceholder({this.failed = false});

  final bool failed;

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: homeBannerAspectRatio,
    child: Stack(
      fit: StackFit.expand,
      children: [
        const SkeletonBox(radius: AppRadius.lg),
        if (failed) const Center(child: Text('No pudimos cargar la imagen.')),
      ],
    ),
  );
}

class _RemainingTime extends StatefulWidget {
  const _RemainingTime({super.key, required this.banner});

  final AdminHomeBanner banner;

  @override
  State<_RemainingTime> createState() => _RemainingTimeState();
}

class _RemainingTimeState extends State<_RemainingTime> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _scheduleUpdate();
  }

  void _scheduleUpdate() {
    final left = widget.banner.endsAt.difference(DateTime.now());
    if (!widget.banner.isActive || left <= Duration.zero) return;
    const minute = Duration(minutes: 1);
    _timer = Timer(left < minute ? left : minute, () {
      setState(() {});
      _scheduleUpdate();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final left = widget.banner.endsAt.difference(DateTime.now());
    if (left <= Duration.zero) return const Text('El banner venció.');
    if (!widget.banner.isActive) return const Text('El banner está inactivo.');
    final days = left.inDays;
    final hours = left.inHours % 24;
    final minutes = left.inMinutes % 60;
    final parts = [
      if (days > 0) days == 1 ? '1 día' : '$days días',
      if (hours > 0) hours == 1 ? '1 hora' : '$hours horas',
      if (days == 0 && minutes > 0) minutes == 1 ? '1 minuto' : '$minutes minutos',
    ];
    return Text('Tiempo restante: ${parts.isEmpty ? 'menos de un minuto' : parts.join(' y ')}');
  }
}
