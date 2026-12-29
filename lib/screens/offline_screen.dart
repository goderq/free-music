import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/offline_cache.dart';
import '../widgets/track_tile.dart';

/// Скачанные треки — воспроизведение без сети.
class OfflineScreen extends StatelessWidget {
  const OfflineScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final tracks = context.watch<OfflineCache>().tracks;

    if (tracks.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.download_for_offline_outlined,
                  color: Colors.white24, size: 64),
              SizedBox(height: 16),
              Text(
                'Офлайн-пусто.\nСкачивайте треки через меню «⋮» —\nони будут играть без интернета.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white54, height: 1.5),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      itemCount: tracks.length,
      itemBuilder: (context, i) => TrackTile(
        track: tracks[i],
        queue: List.of(tracks),
        index: i,
        onRemove: () => OfflineCache.instance.remove(tracks[i].id),
      ),
    );
  }
}
