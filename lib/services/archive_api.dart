import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/track.dart';

/// Каталог свободной музыки из Internet Archive (archive.org).
/// Записи распространяются по лицензиям Creative Commons / Public Domain,
/// поэтому слушать их легально и бесплатно.
class ArchiveApi {
  ArchiveApi._();
  static final ArchiveApi instance = ArchiveApi._();

  static const _base = 'https://archive.org';
  static const _perPage = 40;

  /// Доступные разделы каталога.
  static const sections = <CatalogSection>[
    CatalogSection('Популярное', 'downloads desc', ''),
    CatalogSection('Новое', 'addeddate desc', ''),
    CatalogSection('Рок', 'downloads desc', 'subject:(rock)'),
    CatalogSection('Джаз', 'downloads desc', 'subject:(jazz)'),
    CatalogSection('Электроника', 'downloads desc', 'subject:(electronic)'),
    CatalogSection('Хип-хоп', 'downloads desc', 'subject:(hip hop OR hiphop)'),
    CatalogSection('Классика', 'downloads desc', 'subject:(classical)'),
    CatalogSection('Метал', 'downloads desc', 'subject:(metal)'),
    CatalogSection('Инди', 'downloads desc', 'subject:(indie)'),
    CatalogSection('Блюз', 'downloads desc', 'subject:(blues)'),
    CatalogSection('Регги', 'downloads desc', 'subject:(reggae)'),
    CatalogSection('Фолк', 'downloads desc', 'subject:(folk)'),
  ];

  /// Поиск по названию/исполнителю.
  Future<List<Track>> search(String text, {int page = 1}) async {
    final q = text.trim();
    if (q.isEmpty) return [];
    final escaped = q.replaceAll('"', ' ');
    return _query(
      'mediatype:(audio) AND format:(MP3) AND '
      '(title:("$escaped") OR creator:("$escaped") OR subject:("$escaped"))',
      'downloads desc',
      page,
    );
  }

  /// Каталог раздела.
  Future<List<Track>> section(CatalogSection section, {int page = 1}) async {
    var q = 'mediatype:(audio) AND format:(MP3) AND subject:(music)';
    if (section.filter.isNotEmpty) q = '$q AND ${section.filter}';
    var result = await _query(q, section.sort, page);
    if (result.isEmpty && page == 1) {
      // Запасной вариант, если по subject:(music) ничего не нашлось.
      result = await _query(
        'mediatype:(audio) AND format:(MP3)',
        section.sort,
        page,
      );
    }
    return result;
  }

  Future<List<Track>> _query(String q, String sort, int page) async {
    final uri = Uri.parse('$_base/advancedsearch.php').replace(queryParameters: {
      'q': q,
      'fl[]': ['identifier', 'title', 'creator', 'downloads'],
      'sort[]': [sort],
      'rows': '$_perPage',
      'page': '$page',
      'output': 'json',
    });
    try {
      final response = await http.get(uri).timeout(const Duration(seconds: 20));
      if (response.statusCode != 200) return [];
      final decoded = jsonDecode(response.body);
      final dynamic resp =
          decoded is Map<String, dynamic> ? decoded['response'] : null;
      final dynamic docs = resp is Map<String, dynamic> ? resp['docs'] : null;
      if (docs is! List) return [];
      return docs
          .whereType<Map<String, dynamic>>()
          .map(_docToTrack)
          .where((t) => t.title.trim().isNotEmpty)
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Track _docToTrack(Map<String, dynamic> doc) {
    final id = doc['identifier'] as String? ?? '';
    final creator = doc['creator'];
    final title = (doc['title'] as String?)?.trim();
    return Track(
      id: id,
      title: (title == null || title.isEmpty) ? id : title,
      artist: creator is List
          ? creator.join(', ')
          : (creator?.toString() ?? ''),
      coverUrl: 'https://archive.org/services/img/$id',
    );
  }

  /// Подтягивает прямую ссылку на mp3-файл и длительность трека.
  Future<Track> resolve(Track track) async {
    if (track.streamUrl.isNotEmpty) return track;
    try {
      final uri = Uri.parse('$_base/metadata/${track.id}');
      final response = await http.get(uri).timeout(const Duration(seconds: 20));
      if (response.statusCode != 200) return track;
      final decoded = jsonDecode(response.body);
      final files = decoded is Map<String, dynamic> ? decoded['files'] : null;
      if (files is! List) return track;

      String? name;
      var duration = Duration.zero;

      for (final f in files) {
        if (f is! Map<String, dynamic>) continue;
        final fileName = f['name'] as String? ?? '';
        if (!fileName.toLowerCase().endsWith('.mp3')) continue;
        final format = f['format'] as String? ?? '';
        // Предпочитаем чистый формат MP3 (не VBR и не обрезанные версии).
        if (name == null || format == 'MP3') {
          name ??= fileName;
          duration = _parseLength(f['length']) ?? duration;
          if (format == 'MP3') name = fileName;
        }
      }
      if (name == null) return track;

      final streamUrl = '$_base/download/${track.id}/${Uri.encodeComponent(name)}';
      return track.copyWith(streamUrl: streamUrl, duration: duration);
    } catch (_) {
      return track;
    }
  }

  static Duration? _parseLength(dynamic raw) {
    if (raw == null) return null;
    final s = raw.toString();
    if (s.contains(':')) {
      final parts =
          s.split(':').map((p) => int.tryParse(p.trim()) ?? 0).toList();
      var seconds = 0;
      for (final p in parts) {
        seconds = seconds * 60 + p;
      }
      return Duration(seconds: seconds);
    }
    final value = double.tryParse(s);
    if (value == null) return null;
    return Duration(seconds: value.round());
  }
}

class CatalogSection {
  final String title;
  final String sort;
  final String filter;
  const CatalogSection(this.title, this.sort, this.filter);
}
