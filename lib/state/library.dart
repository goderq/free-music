import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/track.dart';

/// Хранилище избранного и плейлистов (сохраняется на устройстве).
class Library extends ChangeNotifier {
  static const _favKey = 'favorites_v1';
  static const _playlistsKey = 'playlists_v1';

  final List<Track> _favorites = [];
  final List<Playlist> _playlists = [];

  List<Track> get favorites => List.unmodifiable(_favorites);
  List<Playlist> get playlists => List.unmodifiable(_playlists);

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final favRaw = prefs.getString(_favKey);
    if (favRaw != null) {
      try {
        final list = jsonDecode(favRaw) as List<dynamic>;
        _favorites
          ..clear()
          ..addAll(list.map((e) => Track.fromJson(e as Map<String, dynamic>)));
      } catch (_) {}
    }
    final plRaw = prefs.getString(_playlistsKey);
    if (plRaw != null) {
      try {
        final list = jsonDecode(plRaw) as List<dynamic>;
        _playlists
          ..clear()
          ..addAll(list.map((e) => Playlist.fromJson(e as Map<String, dynamic>)));
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _favKey, jsonEncode(_favorites.map((t) => t.toJson()).toList()));
    await prefs.setString(
        _playlistsKey, jsonEncode(_playlists.map((p) => p.toJson()).toList()));
  }

  bool isFavorite(String trackId) => _favorites.any((t) => t.id == trackId);

  Future<void> toggleFavorite(Track track) async {
    if (isFavorite(track.id)) {
      _favorites.removeWhere((t) => t.id == track.id);
    } else {
      _favorites.insert(0, track);
    }
    notifyListeners();
    await _save();
  }

  Future<Playlist> createPlaylist(String name) async {
    final playlist = Playlist(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name.trim().isEmpty ? 'Плейлист' : name.trim(),
      tracks: const [],
    );
    _playlists.insert(0, playlist);
    notifyListeners();
    await _save();
    return playlist;
  }

  Future<void> deletePlaylist(String id) async {
    _playlists.removeWhere((p) => p.id == id);
    notifyListeners();
    await _save();
  }

  Future<void> addToPlaylist(String playlistId, Track track) async {
    final i = _playlists.indexWhere((p) => p.id == playlistId);
    if (i < 0) return;
    final p = _playlists[i];
    if (p.tracks.any((t) => t.id == track.id)) return;
    final updated =
        Playlist(id: p.id, name: p.name, tracks: [...p.tracks, track]);
    _playlists[i] = updated;
    notifyListeners();
    await _save();
  }

  Future<void> removeFromPlaylist(String playlistId, String trackId) async {
    final i = _playlists.indexWhere((p) => p.id == playlistId);
    if (i < 0) return;
    final p = _playlists[i];
    final updated = Playlist(
      id: p.id,
      name: p.name,
      tracks: p.tracks.where((t) => t.id != trackId).toList(),
    );
    _playlists[i] = updated;
    notifyListeners();
    await _save();
  }
}
