import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:just_audio/just_audio.dart';

import '../models/track.dart';
import 'music_api.dart';
import 'offline_cache.dart';

/// Обработчик воспроизведения: just_audio + audio_service.
/// Обеспечивает фоновое воспроизведение, управление с экрана блокировки
/// и виджет на месте.
class PlayerHandler extends BaseAudioHandler with QueueHandler, SeekHandler {
  PlayerHandler._() {
    _player.playbackEventStream.listen(_broadcastState);
    _player.processingStateStream.listen((state) {
      if (state == ProcessingState.completed) {
        unawaited(skipToNext());
      }
      _broadcastState(_player.playbackEvent);
    });
  }

  static final PlayerHandler instance = PlayerHandler._();

  /// Фабрика для AudioService.init — всегда возвращает синглтон.
  factory PlayerHandler() => instance;

  final AudioPlayer _player = AudioPlayer();
  List<Track> _tracks = [];
  int _index = 0;

  List<Track> get tracks => List.unmodifiable(_tracks);
  int get index => _index;
  Track? get current =>
      (_index >= 0 && _index < _tracks.length) ? _tracks[_index] : null;

  Stream<Duration> get positionStream => _player.positionStream;
  Stream<Duration?> get durationStream => _player.durationStream;

  /// Проигрывает список треков начиная с [startIndex].
  Future<void> playAll(List<Track> tracks, {int startIndex = 0}) async {
    if (tracks.isEmpty) return;
    _tracks = List.of(tracks);
    _index = startIndex.clamp(0, _tracks.length - 1);
    queue.add(_tracks.map(_mediaItem).toList());
    await _playCurrent();
  }

  /// Добавляет трек в конец очереди и запускает, если ничего не играет.
  Future<void> addAndPlay(Track track) async {
    final existing = _tracks.indexWhere((t) => t.id == track.id);
    if (existing >= 0) {
      _index = existing;
      queue.add(_tracks.map(_mediaItem).toList());
      await _playCurrent();
      return;
    }
    final wasEmpty = _tracks.isEmpty;
    _tracks.add(track);
    queue.add(_tracks.map(_mediaItem).toList());
    if (wasEmpty) {
      _index = 0;
      await _playCurrent();
    }
  }

  Future<void> _playCurrent() async {
    if (current == null) return;
    var track = current!;
    mediaItem.add(_mediaItem(track));
    // Лениво получаем прямую ссылку на файл.
    track = await MusicApi.instance.resolve(track);
    if (current?.id != track.id) return; // очередь сменилась, пока ждали
    _tracks[_index] = track;
    queue.add(_tracks.map(_mediaItem).toList());
    mediaItem.add(_mediaItem(track));
    try {
      // Офлайн-файл важнее сети: играем с кэша, если трек скачан.
      final local = OfflineCache.instance.pathFor(track.id);
      if (local != null) {
        await _player.setAudioSource(AudioSource.file(local));
      } else {
        await _player.setAudioSource(AudioSource.uri(Uri.parse(track.streamUrl)));
      }
      await _player.play();
    } catch (_) {
      // Нет доступа к файлу — пробуем следующий трек.
      if (_index < _tracks.length - 1) {
        _index++;
        await _playCurrent();
      } else {
        await _player.stop();
      }
    }
  }

  @override
  Future<void> play() => _player.play();

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> stop() async {
    await _player.stop();
    await super.stop();
  }

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> skipToNext() async {
    if (_index < _tracks.length - 1) {
      _index++;
      await _playCurrent();
    } else {
      await _player.stop();
      mediaItem.add(null);
    }
  }

  @override
  Future<void> skipToPrevious() async {
    // Если прошло больше 3 секунд — перематываем в начало, как в плеерах.
    if (_player.position > const Duration(seconds: 3)) {
      await _player.seek(Duration.zero);
      return;
    }
    if (_index > 0) {
      _index--;
      await _playCurrent();
    } else {
      await _player.seek(Duration.zero);
    }
  }

  @override
  Future<void> skipToQueueItem(int index) async {
    if (index < 0 || index >= _tracks.length) return;
    _index = index;
    await _playCurrent();
  }

  @override
  Future<void> onTaskRemoved() async {
    await _player.stop();
    await super.onTaskRemoved();
  }

  MediaItem _mediaItem(Track t) => MediaItem(
        id: t.id,
        title: t.title,
        artist: t.artist,
        album: t.album.isEmpty ? 'Free Music' : t.album,
        artUri: t.coverUrl.isEmpty ? null : Uri.parse(t.coverUrl),
        duration: t.duration == Duration.zero ? null : t.duration,
      );

  void _broadcastState(PlaybackEvent event) {
    final playing = _player.playing;
    playbackState.add(
      playbackState.value.copyWith(
        controls: [
          MediaControl.skipToPrevious,
          playing ? MediaControl.pause : MediaControl.play,
          MediaControl.skipToNext,
          MediaControl.stop,
        ],
        systemActions: const {
          MediaAction.seek,
          MediaAction.seekForward,
          MediaAction.seekBackward,
        },
        androidCompactActionIndices: const [0, 1, 2],
        processingState: _mapState(event.processingState),
        playing: playing,
        updatePosition: _player.position,
        speed: _player.speed,
        queueIndex: _index,
      ),
    );
  }

  static AudioProcessingState _mapState(ProcessingState state) {
    switch (state) {
      case ProcessingState.idle:
        return AudioProcessingState.idle;
      case ProcessingState.loading:
      case ProcessingState.buffering:
        return AudioProcessingState.buffering;
      case ProcessingState.ready:
        return AudioProcessingState.ready;
      case ProcessingState.completed:
        return AudioProcessingState.completed;
    }
  }
}

/// Инициализация плеера. Вызывается один раз при старте приложения.
Future<PlayerHandler> initPlayer() async {
  await AudioService.init(
    builder: PlayerHandler.new,
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'com.freemusic.player',
      androidNotificationChannelName: 'Воспроизведение музыки',
      androidNotificationOngoing: true,
      androidStopForegroundOnPause: true,
    ),
  );
  return PlayerHandler.instance;
}
