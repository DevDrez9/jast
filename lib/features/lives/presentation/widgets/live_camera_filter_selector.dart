import 'package:flutter/material.dart';

import '../../application/live_camera_filter.dart';
import '../../application/live_publisher_controller.dart';

class LiveCameraFilterSelector extends StatelessWidget {
  const LiveCameraFilterSelector({
    super.key,
    required this.publisher,
    this.enabled = true,
  });

  final LivePublisherController publisher;
  final bool enabled;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: publisher,
    builder: (context, _) {
      if (!publisher.canFilter) return const SizedBox.shrink();
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          spacing: 8,
          children: [
            for (final filter in LiveCameraFilter.values)
              ChoiceChip(
                label: Text(filter.label),
                selected: publisher.filter == filter,
                onSelected: enabled
                    ? (selected) {
                        if (selected) publisher.setFilter(filter);
                      }
                    : null,
              ),
          ],
        ),
      );
    },
  );
}
