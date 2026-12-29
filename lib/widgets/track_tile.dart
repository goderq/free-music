import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/track.dart';
import '../services/player_handler.dart';
import '../state/library.dart';

/// Строка трека в списках каталога, поиска и плейлистов.
class TrackTile extends StatelessWidget {
  const TrackTile({
    super.key,
    required this.track,
    required this.queue,
    this.index = 0,
    this.onRemove,
  });

  final Track track;
  final List<Track> queue;
  final int index;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final library = context.watch<Library>();
    final favorite = library.isFavorite(track.id);

    return ListTile(
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          width: 48,
          height: 48,
          child: track.coverUrl.isEmpty
              ? const ColoredBox(color: Color(0xFF2A2A32), child: Icon(Icons.music_note, color: Colors.white54))
              : Image.network(
                  track.coverUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const ColoredBox(
                    color: Color(0xFF2A2A32),
                    child: Icon(Icons.music_note, color: Colors.white54),
                  ),
                ),
        ),
      ),
      title: Text(
        track.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        track.artist.isEmpty ? '—' : track.artist,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: Colors.white54, fontSize: 13),
      ),
      onTap: () => PlayerHandler.instance.playAll(queue, startIndex: index),
      trailing: PopupMenuButton<String>(
        icon: const Icon(Icons.more_vert, color: Colors.white54),
        color: const Color(0xFF1E1E24),
        onSelected: (value) async {
          switch (value) {
            case 'fav':
              await library.toggleFavorite(track);
            case 'add':
              _showPlaylistPicker(context, library, track);
            case 'remove':
              onRemove?.call();
          }
        },
        itemBuilder: (_) => [
          PopupMenuItem(
            value: 'fav',
            child: Row(
              children: [
                Icon(favorite ? Icons.favorite : Icons.favorite_border,
                    color: favorite ? Colors.redAccent : Colors.white70, size: 20),
                const SizedBox(width: 10),
                Text(favorite ? 'Убрать из избранного' : 'В избранное',
                    style: const TextStyle(color: Colors.white)),
              ],
            ),
          ),
          const PopupMenuItem(
            value: 'add',
            child: Row(
              children: [
                Icon(Icons.playlist_add, color: Colors.white70, size: 20),
                SizedBox(width: 10),
                Text('В плейлист', style: TextStyle(color: Colors.white)),
              ],
            ),
          ),
          if (onRemove != null)
            const PopupMenuItem(
              value: 'remove',
              child: Row(
                children: [
                  Icon(Icons.delete_outline, color: Colors.white70, size: 20),
                  SizedBox(width: 10),
                  Text('Удалить', style: TextStyle(color: Colors.white)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  void _showPlaylistPicker(BuildContext context, Library library, Track track) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF141419),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text('Добавить в плейлист',
                    style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700)),
              ),
              if (library.playlists.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('Плейлистов пока нет — создайте во вкладке «Плейлисты»',
                      style: TextStyle(color: Colors.white54)),
                ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final p in library.playlists)
                      ListTile(
                        leading: const Icon(Icons.queue_music, color: Colors.white70),
                        title: Text(p.name,
                            style: const TextStyle(color: Colors.white)),
                        subtitle: Text('${p.tracks.length} треков',
                            style: const TextStyle(color: Colors.white38, fontSize: 12)),
                        onTap: () async {
                          await library.addToPlaylist(p.id, track);
                          if (sheetContext.mounted) Navigator.pop(sheetContext);
                        },
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
