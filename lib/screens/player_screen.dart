import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/player_handler.dart';
import '../state/library.dart';

/// Полноэкранный плеер: обложка, перемотка, очередь, избранное.
class PlayerScreen extends StatelessWidget {
  const PlayerScreen({super.key});

  String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final handler = PlayerHandler.instance;

    return Scaffold(
      backgroundColor: const Color(0xFF121216),
      body: StreamBuilder<MediaItem?>(
        stream: handler.mediaItem,
        builder: (context, snapshot) {
          final item = snapshot.data;
          if (item == null) {
            return const Center(
              child: Text('Ничего не играет',
                  style: TextStyle(color: Colors.white54)),
            );
          }
          final library = context.watch<Library>();
          // Текущий трек из очереди плеера (чтобы знать его id для избранного).
          final current = handler.current;
          final favorite =
              current != null && library.isFavorite(current.id);

          return SafeArea(
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.keyboard_arrow_down,
                          color: Colors.white, size: 32),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const Expanded(
                      child: Text('Сейчас играет',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: Colors.white54,
                              fontWeight: FontWeight.w600)),
                    ),
                    IconButton(
                      icon: Icon(
                        favorite ? Icons.favorite : Icons.favorite_border,
                        color: favorite ? Colors.redAccent : Colors.white70,
                      ),
                      onPressed: current == null
                          ? null
                          : () => library.toggleFavorite(current),
                    ),
                  ],
                ),
                const Spacer(),
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: SizedBox(
                    width: 280,
                    height: 280,
                    child: item.artUri == null
                        ? Container(
                            color: const Color(0xFF24242C),
                            child: const Icon(Icons.music_note,
                                color: Colors.white30, size: 96),
                          )
                        : Image.network(
                            item.artUri.toString(),
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              color: const Color(0xFF24242C),
                              child: const Icon(Icons.music_note,
                                  color: Colors.white30, size: 96),
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 28),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Column(
                    children: [
                      Text(
                        item.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        item.artist ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Colors.white54, fontSize: 16),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                _SeekBar(onSeek: handler.seek, fmt: _fmt),
                const SizedBox(height: 8),
                _Controls(handler: handler),
                const Spacer(),
                _QueueSheet(handler: handler),
                const SizedBox(height: 8),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _SeekBar extends StatelessWidget {
  const _SeekBar({required this.onSeek, required this.fmt});

  final Future<void> Function(Duration) onSeek;
  final String Function(Duration) fmt;

  @override
  Widget build(BuildContext context) {
    final handler = PlayerHandler.instance;
    return StreamBuilder<Duration?>(
      stream: handler.durationStream,
      builder: (context, durationSnap) {
        final total = durationSnap.data ?? Duration.zero;
        return StreamBuilder<Duration>(
          stream: handler.positionStream,
          builder: (context, positionSnap) {
            var position = positionSnap.data ?? Duration.zero;
            if (total > Duration.zero && position > total) position = total;
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  SliderTheme(
                    data: SliderThemeData(
                      activeTrackColor: const Color(0xFF7C5CFF),
                      inactiveTrackColor: Colors.white12,
                      thumbColor: const Color(0xFF7C5CFF),
                      trackHeight: 4,
                    ),
                    child: Slider(
                      value: position.inMilliseconds
                          .clamp(0, total.inMilliseconds)
                          .toDouble(),
                      max: total == Duration.zero
                          ? 1
                          : total.inMilliseconds.toDouble(),
                      onChanged: total == Duration.zero
                          ? null
                          : (v) =>
                              onSeek(Duration(milliseconds: v.round())),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(fmt(position),
                          style: const TextStyle(
                              color: Colors.white54, fontSize: 12)),
                      Text(fmt(total),
                          style: const TextStyle(
                              color: Colors.white54, fontSize: 12)),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({required this.handler});

  final PlayerHandler handler;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<PlaybackState>(
      stream: handler.playbackState,
      builder: (context, snapshot) {
        final playing = snapshot.data?.playing ?? false;
        final buffering =
            snapshot.data?.processingState == AudioProcessingState.buffering;
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              iconSize: 40,
              color: Colors.white,
              icon: const Icon(Icons.skip_previous),
              onPressed: handler.skipToPrevious,
            ),
            const SizedBox(width: 16),
            GestureDetector(
              onTap: () {
                if (playing) {
                  handler.pause();
                } else {
                  handler.play();
                }
              },
              child: Container(
                width: 72,
                height: 72,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0xFF7C5CFF),
                ),
                child: buffering
                    ? const Padding(
                        padding: EdgeInsets.all(22),
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 3),
                      )
                    : Icon(
                        playing ? Icons.pause : Icons.play_arrow,
                        color: Colors.white,
                        size: 44,
                      ),
              ),
            ),
            const SizedBox(width: 16),
            IconButton(
              iconSize: 40,
              color: Colors.white,
              icon: const Icon(Icons.skip_next),
              onPressed: handler.skipToNext,
            ),
          ],
        );
      },
    );
  }
}

class _QueueSheet extends StatelessWidget {
  const _QueueSheet({required this.handler});

  final PlayerHandler handler;

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: () {
        showModalBottomSheet(
          context: context,
          backgroundColor: const Color(0xFF141419),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          builder: (sheetContext) {
            final tracks = handler.tracks;
            return SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('Очередь',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w700)),
                  ),
                  Flexible(
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: tracks.length,
                      itemBuilder: (context, i) {
                        final t = tracks[i];
                        final current = i == handler.index;
                        return ListTile(
                          dense: true,
                          title: Text(t.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  color: current
                                      ? const Color(0xFF9B87FF)
                                      : Colors.white,
                                  fontWeight: current
                                      ? FontWeight.w700
                                      : FontWeight.w500)),
                          subtitle: Text(t.artist,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: Colors.white38, fontSize: 12)),
                          onTap: () {
                            handler.skipToQueueItem(i);
                            Navigator.pop(sheetContext);
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
      icon: const Icon(Icons.queue_music, color: Colors.white54, size: 20),
      label: Text('Очередь · ${handler.tracks.length}',
          style: const TextStyle(color: Colors.white54)),
    );
  }
}
