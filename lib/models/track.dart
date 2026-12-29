import 'dart:convert';

/// Трек из открытого каталога (Internet Archive — свободные CC/ Public domain записи).
class Track {
  final String id;
  final String title;
  final String artist;
  final String album;
  final String coverUrl;
  final String streamUrl;
  final Duration duration;

  const Track({
    required this.id,
    required this.title,
    this.artist = 'Неизвестный исполнитель',
    this.album = '',
    this.coverUrl = '',
    this.streamUrl = '',
    this.duration = Duration.zero,
  });

  Track copyWith({
    String? title,
    String? artist,
    String? album,
    String? coverUrl,
    String? streamUrl,
    Duration? duration,
  }) {
    return Track(
      id: id,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      album: album ?? this.album,
      coverUrl: coverUrl ?? this.coverUrl,
      streamUrl: streamUrl ?? this.streamUrl,
      duration: duration ?? this.duration,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'artist': artist,
        'album': album,
        'coverUrl': coverUrl,
        'streamUrl': streamUrl,
        'duration': duration.inMilliseconds,
      };

  factory Track.fromJson(Map<String, dynamic> json) => Track(
        id: json['id'] as String,
        title: json['title'] as String,
        artist: json['artist'] as String? ?? '',
        album: json['album'] as String? ?? '',
        coverUrl: json['coverUrl'] as String? ?? '',
        streamUrl: json['streamUrl'] as String? ?? '',
        duration: Duration(milliseconds: (json['duration'] as num?)?.toInt() ?? 0),
      );

  String encode() => jsonEncode(toJson());

  factory Track.decode(String source) =>
      Track.fromJson(jsonDecode(source) as Map<String, dynamic>);
}

class Playlist {
  final String id;
  final String name;
  final List<Track> tracks;

  const Playlist({required this.id, required this.name, required this.tracks});

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'tracks': tracks.map((t) => t.toJson()).toList(),
      };

  factory Playlist.fromJson(Map<String, dynamic> json) => Playlist(
        id: json['id'] as String,
        name: json['name'] as String,
        tracks: (json['tracks'] as List<dynamic>)
            .map((t) => Track.fromJson(t as Map<String, dynamic>))
            .toList(),
      );
}
