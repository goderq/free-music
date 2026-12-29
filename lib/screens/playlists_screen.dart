import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/track.dart';
import '../services/player_handler.dart';
import '../state/library.dart';
import '../widgets/track_tile.dart';

/// Список плейлистов.
class PlaylistsScreen extends StatelessWidget {
  const PlaylistsScreen({super.key});

  Future<void> _create(BuildContext context, Library library) async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E24),
        title: const Text('Новый плейлист',
            style: TextStyle(color: Colors.white, fontSize: 17)),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: 'Название',
            hintStyle: TextStyle(color: Colors.white38),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Отмена', style: TextStyle(color: Colors.white54)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text),
            child: const Text('Создать',
                style: TextStyle(color: Color(0xFF7C5CFF))),
          ),
        ],
      ),
    );
    if (name != null) await library.createPlaylist(name);
  }

  @override
  Widget build(BuildContext context) {
    final library = context.watch<Library>();
    final playlists = library.playlists;

    if (playlists.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.queue_music, color: Colors.white24, size: 64),
              const SizedBox(height: 16),
              const Text(
                'Плейлистов пока нет',
                style: TextStyle(color: Colors.white54),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => _create(context, library),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF7C5CFF),
                ),
                icon: const Icon(Icons.add),
                label: const Text('Создать плейлист'),
              ),
            ],
          ),
        ),
      );
    }

    return ListView(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => _create(context, library),
              icon: const Icon(Icons.add, color: Color(0xFF7C5CFF)),
              label: const Text('Новый',
                  style: TextStyle(color: Color(0xFF7C5CFF))),
            ),
          ),
        ),
        for (final p in playlists)
          ListTile(
            leading: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: const Color(0xFF7C5CFF).withValues(alpha: 0.25),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.queue_music, color: Color(0xFFB9A8FF)),
            ),
            title: Text(p.name,
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w600)),
            subtitle: Text('${p.tracks.length} треков',
                style: const TextStyle(color: Colors.white54, fontSize: 13)),
            trailing: const Icon(Icons.chevron_right, color: Colors.white38),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => PlaylistDetailScreen(playlistId: p.id),
              ),
            ),
          ),
      ],
    );
  }
}

/// Треки внутри плейлиста.
class PlaylistDetailScreen extends StatelessWidget {
  const PlaylistDetailScreen({super.key, required this.playlistId});

  final String playlistId;

  @override
  Widget build(BuildContext context) {
    final library = context.watch<Library>();
    final matches =
        library.playlists.where((p) => p.id == playlistId).toList();
    final playlist = matches.isEmpty ? null : matches.first;

    if (playlist == null) {
      return const Scaffold(
        backgroundColor: Color(0xFF121216),
        body: Center(child: Text('Плейлист удалён',
            style: TextStyle(color: Colors.white54))),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF121216),
      appBar: AppBar(
        backgroundColor: const Color(0xFF121216),
        foregroundColor: Colors.white,
        title: Text(playlist.name,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () async {
              await library.deletePlaylist(playlist.id);
              if (context.mounted) Navigator.pop(context);
            },
          ),
        ],
      ),
      body: playlist.tracks.isEmpty
          ? const Center(
              child: Text('Плейлист пуст\nДобавьте треки через меню «⋮»',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white54, height: 1.5)),
            )
          : ListView.builder(
              itemCount: playlist.tracks.length,
              itemBuilder: (context, i) => TrackTile(
                track: playlist.tracks[i],
                queue: List.of(playlist.tracks),
                index: i,
                onRemove: () =>
                    library.removeFromPlaylist(playlist.id, playlist.tracks[i].id),
              ),
            ),
      bottomNavigationBar: playlist.tracks.isEmpty
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: FilledButton.icon(
                  onPressed: () => _playAll(context, playlist.tracks),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF7C5CFF),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Слушать',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ),
    );
  }

  void _playAll(BuildContext context, List<Track> tracks) {
    PlayerHandler.instance.playAll(tracks);
  }
}
