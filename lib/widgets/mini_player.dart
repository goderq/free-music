import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';

import '../screens/player_screen.dart';
import '../services/player_handler.dart';

/// Мини-плеер над нижней навигацией.
class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<MediaItem?>(
      stream: PlayerHandler.instance.mediaItem,
      builder: (context, snapshot) {
        final item = snapshot.data;
        if (item == null) return const SizedBox.shrink();

        return Material(
          color: const Color(0xFF1E1E24),
          child: InkWell(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const PlayerScreen()),
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: Colors.white.withValues(alpha: 0.08))),
              ),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: SizedBox(
                      width: 40,
                      height: 40,
                      child: item.artUri == null
                          ? const ColoredBox(
                              color: Color(0xFF2A2A32),
                              child: Icon(Icons.music_note, color: Colors.white54, size: 22),
                            )
                          : Image.network(
                              item.artUri.toString(),
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => const ColoredBox(
                                color: Color(0xFF2A2A32),
                                child: Icon(Icons.music_note, color: Colors.white54, size: 22),
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(item.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 14)),
                        Text(item.artist ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white54, fontSize: 12)),
                      ],
                    ),
                  ),
                  _PlayButton(),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _PlayButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<PlaybackState>(
      stream: PlayerHandler.instance.playbackState,
      builder: (context, snapshot) {
        final playing = snapshot.data?.playing ?? false;
        return IconButton(
          iconSize: 30,
          color: Colors.white,
          onPressed: () {
            final handler = PlayerHandler.instance;
            if (playing) {
              handler.pause();
            } else {
              handler.play();
            }
          },
          icon: Icon(playing ? Icons.pause_circle : Icons.play_circle),
        );
      },
    );
  }
}
