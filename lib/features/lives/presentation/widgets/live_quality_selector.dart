import 'package:flutter/material.dart';
import '../../application/live_publisher_controller.dart';
import '../../application/live_room_options.dart';

class LiveQualitySelector extends StatelessWidget {
  const LiveQualitySelector(this.publisher, {super.key, this.enabled = true});
  final LivePublisherController publisher;
  final bool enabled;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: publisher,
    builder: (context, _) => ListTile(
      title: const Text('Calidad de transmisión'),
      subtitle: publisher.quality == LiveQuality.hd1080
          ? const Text('Pide buen internet a tus espectadores')
          : null,
      trailing: DropdownButton<LiveQuality>(
        value: publisher.quality,
        items: [
          for (final quality in LiveQuality.values)
            if (quality != LiveQuality.hd1080 || publisher.fullHd)
              DropdownMenuItem(value: quality, child: Text(quality.label)),
        ],
        onChanged: !enabled
            ? null
            : (value) async {
                if (value == null) return;
                final ok = await publisher.setQuality(value);
                if (!ok && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'No se pudo guardar la calidad. Inténtalo de nuevo.',
                      ),
                    ),
                  );
                }
              },
      ),
    ),
  );
}
