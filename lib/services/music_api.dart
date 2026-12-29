import '../models/track.dart';
import 'package:http/http.dart' as http;

/// Каталог свободной музыки Mixkit (mixkit.co).
/// Треки распространяются по бесплатной лицензии Mixkit Free License,
/// поэтому слушать их легально и бесплатно.
class MusicApi {
  MusicApi._();
  static final MusicApi instance = MusicApi._();

  static const _base = 'https://mixkit.co';
  static const _userAgent =
      'Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15';

  /// Разделы каталога. Каждый раздел — набор путей страниц Mixkit:
  /// жанров, настроений и тегов (все проверены, отдают mp3-карточки).
  static const sections = <CatalogSection>[
    CatalogSection('Популярное', ['']),
    CatalogSection('Новое', ['?sort=new']),
    CatalogSection('Рок', [
      'rock', 'classic-rock', 'hard-rock', 'blues-rock',
      'rock-and-roll', 'psychedelic-rock', 'surf', 'post-rock',
    ]),
    CatalogSection('Метал', ['metal', 'nu-metal']),
    CatalogSection('Джаз', [
      'jazz', 'acid-jazz', 'jazz-funk', 'jazz-fusion', 'jazz-rock',
      'nu-jazz', 'swing', 'bossa-nova', 'jazz-blues',
    ]),
    CatalogSection('Электроника', [
      'electronic', 'electronica', 'edm', 'downtempo', 'techno', 'house',
      'deep-house', 'tech-house', 'trance', 'electro-house', 'dubstep',
      'future-bass', 'breakbeat',
    ]),
    CatalogSection('Хип-хоп', ['hip-hop', 'trap', 'grime']),
    CatalogSection('Классика', [
      'classical', 'film-and-orchestral', 'orchestral-hybrid', 'medieval',
      'gregorian-chant', 'new-age', 'minimalism',
    ]),
    CatalogSection('Инди', ['indie', 'indie-pop', 'indie-folk', 'dream-pop']),
    CatalogSection('Блюз', ['blues', 'blues-rock', 'soul', 'neo-soul']),
    CatalogSection('Фолк', [
      'folk', 'folk-pop', 'folktronica', 'contemporary-folk', 'bluegrass',
      'americana',
    ]),
    CatalogSection('Поп', [
      'pop', 'dance-pop', 'synthpop', 'electropop', 'latin-pop',
      'orchestral-pop',
    ]),
    CatalogSection('Кантри', ['country', 'country-rock', 'cowboy-western', 'rockabilly']),
    CatalogSection('Фанк и диско', ['funk', 'funk-rock', 'disco']),
    CatalogSection('R&B', ['contemporary-r-and-b']),
    CatalogSection('Мировая', ['world', 'world-fusion', 'traditional']),
    CatalogSection('Латина', ['reggaeton', 'latin']),
    CatalogSection('Саундтреки', [
      'film-score', 'trailer-music', 'corporate-music', 'underscore',
    ]),
    CatalogSection('Эмбиент', ['ambient', 'atmospheres', 'drone-music', 'lo-fi-beats']),
    CatalogSection('Лоунж', ['lounge', 'chillout', 'easy-listening']),
    CatalogSection('Радостное', ['mood/happy', 'mood/cheerful', 'mood/joyful', 'mood/upbeat']),
    CatalogSection('Грустное', ['mood/sad', 'mood/melancholic', 'mood/lonely']),
    CatalogSection('Романтика', ['mood/romantic', 'mood/affectionate', 'mood/tender']),
    CatalogSection('Энергия', ['mood/energetic', 'mood/driving', 'mood/powerful']),
    CatalogSection('Спокойствие', [
      'mood/calm', 'mood/peaceful', 'mood/relaxed', 'mood/serene',
      'mood/meditative',
    ]),
    CatalogSection('Мрачное', ['mood/dark', 'mood/menacing', 'mood/suspenseful']),
    CatalogSection('Лето', ['tag/summer', 'tag/beach', 'tag/sea']),
    CatalogSection('Вечеринка', ['tag/parties', 'tag/nightlife']),
    CatalogSection('В дорогу', ['tag/road-trip', 'tag/travel']),
    CatalogSection('Рождество', ['tag/christmas']),
    CatalogSection('Тренировка', ['tag/workout', 'tag/sports']),
    CatalogSection('Любовь', ['tag/love']),
  ];

  /// Поиск по названию/исполнителю/тегу.
  Future<List<Track>> search(String text, {int page = 1}) async {
    final q = text.trim();
    if (q.isEmpty || page > 1) return [];
    final uri = Uri.parse(
        '$_base/free-stock-music/discover/${Uri.encodeComponent(q)}/');
    return _fetchPage(uri);
  }

  /// Каталог раздела: загружает все пути раздела параллельно, снимает дубли.
  Future<List<Track>> section(CatalogSection section, {int page = 1}) async {
    if (page > 1) return [];
    final results = await Future.wait(
        section.paths.map((p) => _fetchPage(_uriFor(p))));
    final seen = <String>{};
    final merged = <Track>[];
    for (final list in results) {
      for (final t in list) {
        if (seen.add(t.id)) merged.add(t);
      }
    }
    return merged;
  }

  Uri _uriFor(String path) {
    const base = '$_base/free-stock-music/';
    if (path.isEmpty || path.startsWith('?')) return Uri.parse('$base$path');
    return Uri.parse('$base$path/');
  }

  Future<List<Track>> _fetchPage(Uri uri) async {
    try {
      final response = await http
          .get(uri, headers: {'User-Agent': _userAgent})
          .timeout(const Duration(seconds: 20));
      if (response.statusCode != 200) return [];
      return _parseCards(response.body);
    } catch (_) {
      return [];
    }
  }

  static final _cardSplit = RegExp(r'<div class="item-grid__item">');
  static final _urlRe =
      RegExp(r'data-audio-player-preview-url-value="([^"]+)"');
  static final _titleRe = RegExp(
      r'<h2 class="item-grid-card__title">\s*(.*?)\s*</h2>',
      dotAll: true);
  static final _authorRe = RegExp(
      r'item-grid-music-preview__author">\s*by\s+(.*?)\s*</p>',
      dotAll: true);
  static final _durationRe =
      RegExp(r'data-test-id="duration">\s*([^<]+?)\s*<', dotAll: true);
  static final _idRe = RegExp(r'music/(\d+)/');

  /// Разбирает страницу каталога/поиска на карточки треков.
  static List<Track> _parseCards(String html) {
    final tracks = <Track>[];
    final cards = html.split(_cardSplit);
    for (var i = 1; i < cards.length; i++) {
      final card = cards[i];
      final url = _urlRe.firstMatch(card)?.group(1);
      if (url == null || !url.endsWith('.mp3')) continue;
      final title = _decode(_titleRe.firstMatch(card)?.group(1) ?? '');
      if (title.isEmpty) continue;
      final artist = _decode(_authorRe.firstMatch(card)?.group(1) ?? '');
      final duration = _parseDuration(_durationRe.firstMatch(card)?.group(1));
      final id = _idRe.firstMatch(url)?.group(1) ?? url;
      tracks.add(Track(
        id: 'mixkit-$id',
        title: title,
        artist: artist,
        streamUrl: url,
        duration: duration,
      ));
    }
    return tracks;
  }

  static String _decode(String s) => s
      .replaceAll('&#39;', "'")
      .replaceAll('&quot;', '"')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&amp;', '&');

  static Duration _parseDuration(String? raw) {
    if (raw == null) return Duration.zero;
    final parts = raw.trim().split(':');
    if (parts.length != 2) return Duration.zero;
    final m = int.tryParse(parts[0].trim());
    final s = int.tryParse(parts[1].trim());
    if (m == null || s == null) return Duration.zero;
    return Duration(minutes: m, seconds: s);
  }

  /// Прямая ссылка на mp3 уже известна — дополнительных запросов не нужно.
  Future<Track> resolve(Track track) async => track;
}

class CatalogSection {
  final String title;
  final List<String> paths;
  const CatalogSection(this.title, this.paths);
}
