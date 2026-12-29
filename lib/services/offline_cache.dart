import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/track.dart';
import 'music_api.dart';

/// Офлайн-кэш: скачанные mp3-файлы и их метаданные.
/// Воспроизведение идёт с файла — работает без сети.
class OfflineCache extends ChangeNotifier {
  OfflineCache._();
  static final OfflineCache instance = OfflineCache._();

  static const _key = 'offline_tracks_v1';

  final List<Track> _tracks = [];
  Directory? _dir;

  List<Track> get tracks => List.unmodifiable(_tracks);

  Future<void> init() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}/offline');
    if (!await dir.exists()) await dir.create(recursive: true);
    _dir = dir;

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw != null) {
      try {
        final list = jsonDecode(raw) as List<dynamic>;
        _tracks
          ..clear()
          ..addAll(
              list.map((e) => Track.fromJson(e as Map<String, dynamic>)));
      } catch (_) {}
    }
    // Убираем записи, чьи файлы исчезли.
    _tracks.removeWhere((t) => !File('${dir.path}/${_safe(t.id)}.mp3').existsSync());
    notifyListeners();
  }

  bool isDownloaded(String trackId) => _tracks.any((t) => t.id == trackId);

  /// Локальный путь к файлу или null, если трек не скачан.
  String? pathFor(String trackId) {
    final dir = _dir;
    if (dir == null || !isDownloaded(trackId)) return null;
    final file = File('${dir.path}/${_safe(trackId)}.mp3');
    return file.existsSync() ? file.path : null;
  }

  static String _safe(String id) =>
      id.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');

  /// Скачивает mp3 в кэш. Бросает исключение при сбое.
  Future<void> download(Track track) async {
    if (isDownloaded(track.id)) return;
    var t = track;
    if (t.streamUrl.isEmpty) t = await MusicApi.instance.resolve(t);
    if (t.streamUrl.isEmpty) throw Exception('Нет ссылки на файл');
    final resp = await http
        .get(Uri.parse(t.streamUrl))
        .timeout(const Duration(seconds: 60));
    if (resp.statusCode != 200 || resp.bodyBytes.isEmpty) {
      throw Exception('Скачивание не удалось (HTTP ${resp.statusCode})');
    }
    final dir = _dir;
    if (dir == null) throw Exception('Кэш не инициализирован');
    final file = File('${dir.path}/${_safe(t.id)}.mp3');
    await file.writeAsBytes(resp.bodyBytes, flush: true);
    _tracks.insert(0, t);
    notifyListeners();
    await _save();
  }

  Future<void> remove(String trackId) async {
    final i = _tracks.indexWhere((t) => t.id == trackId);
    if (i < 0) return;
    final dir = _dir;
    if (dir != null) {
      final file = File('${dir.path}/${_safe(trackId)}.mp3');
      if (await file.exists()) await file.delete();
    }
    _tracks.removeAt(i);
    notifyListeners();
    await _save();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _key, jsonEncode(_tracks.map((t) => t.toJson()).toList()));
  }
}
