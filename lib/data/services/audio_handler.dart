import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:just_audio/just_audio.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:vyonixmusic/data/models/app_theme_profile.dart';
import 'package:vyonixmusic/data/models/playback_mode.dart';
import 'package:vyonixmusic/data/models/song.dart';
import 'package:vyonixmusic/data/services/equalizer_service.dart';
import 'package:vyonixmusic/presentation/widgets/album_art_widget.dart';

class VyonixAudioHandler extends BaseAudioHandler
    with QueueHandler, SeekHandler {
  VyonixAudioHandler({
    EqualizerService? equalizerService,
    OnAudioQuery? audioQuery,
  })  : _equalizerService = equalizerService ?? EqualizerService(),
        _audioQuery = audioQuery ?? OnAudioQuery() {
    _init();
  }

  final AudioPlayer _player = AudioPlayer();
  final EqualizerService _equalizerService;
  final OnAudioQuery _audioQuery;
  final Map<int, Uri?> _artworkUriCache = {};
  final List<Song> _queue = [];
  final List<int> _shuffleOrder = [];
  PlaybackRepeatMode _repeatMode = PlaybackRepeatMode.off;
  bool _shuffleEnabled = false;
  int _queueIndex = 0;
  int _shufflePosition = 0;

  AudioPlayer get player => _player;
  List<Song> get songsQueue => List.unmodifiable(_queue);
  List<Song> get playbackQueue {
    if (!_shuffleEnabled || _shuffleOrder.isEmpty) {
      return List.unmodifiable(_queue);
    }
    return List.unmodifiable(
      _shuffleOrder.map(_effectiveSongAt).toList(growable: false),
    );
  }
  List<int> get playbackQueueOrder {
    if (!_shuffleEnabled || _shuffleOrder.isEmpty) {
      return List<int>.generate(_queue.length, (i) => i, growable: false);
    }
    return List<int>.unmodifiable(_shuffleOrder);
  }
  PlaybackRepeatMode get repeatMode => _repeatMode;
  bool get shuffleEnabled => _shuffleEnabled;
  int get queueIndex => _queueIndex;
  EqualizerService get equalizerService => _equalizerService;

  Future<void> _init() async {
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.music());

    _player.playbackEventStream.listen(_broadcastState);
    _player.playerStateStream.listen((_) => _broadcastState());

    _player.processingStateStream.listen((state) async {
      if (state == ProcessingState.completed) {
        await skipToNext();
      }
    });

    await _equalizerService.init();
  }

  Future<void> attachEqualizer() async {
    if (kIsWeb) return;
    await _equalizerService.attachToSession(_player.androidAudioSessionId ?? 0);
  }

  Future<void> setQueue(
    List<Song> songs, {
    int startIndex = 0,
    bool autoPlay = true,
  }) async {
    _queue
      ..clear()
      ..addAll(songs);
    _queueIndex = songs.isEmpty
        ? 0
        : startIndex.clamp(0, songs.length - 1);
    _rebuildShuffleOrder(startIndex: _queueIndex);

    queue.add(_queue.map(_songToMediaItem).toList());
    await _loadCurrent(autoPlay: autoPlay);
    await attachEqualizer();
  }

  Future<void> playSong(Song song, {List<Song>? contextQueue}) async {
    final queueSongs = contextQueue ?? _queue;
    final index = queueSongs.indexWhere((s) => s.id == song.id);
    if (index >= 0) {
      await setQueue(queueSongs, startIndex: index);
    } else {
      await setQueue([song], startIndex: 0);
    }
  }

  Future<void> playQueueIndex(int index) async {
    if (_queue.isEmpty || index < 0 || index >= _queue.length) return;
    _queueIndex = index;
    _syncShufflePosition(index);
    await _loadCurrent();
  }

  Future<void> _loadCurrent({bool autoPlay = true}) async {
    if (_queue.isEmpty) return;
    final song = _effectiveSongAt(_queueIndex);
    final item = await _songToMediaItemWithArtwork(song);

    mediaItem.add(item);
    playbackState.add(
      playbackState.value.copyWith(
        queueIndex: _queueIndex,
        processingState: AudioProcessingState.loading,
      ),
    );

    await _loadAudioSource(song);
    if (autoPlay) {
      await _player.play();
    }
    await attachEqualizer();
  }

  Future<void> _loadAudioSource(Song song) async {
    final candidates = <AudioSource>[
      if (song.data.isNotEmpty)
        if (song.data.startsWith('content://') || song.data.startsWith('file://'))
          AudioSource.uri(Uri.parse(song.data))
        else
          AudioSource.file(song.data),
      if (song.uri != null && song.uri!.isNotEmpty)
        AudioSource.uri(Uri.parse(song.uri!)),
      if (song.data.isNotEmpty && !song.data.startsWith('content://'))
        AudioSource.uri(Uri.file(song.data)),
    ];

    Object? lastError;
    for (final source in candidates) {
      try {
        await _player.setAudioSource(source);
        return;
      } catch (e) {
        lastError = e;
      }
    }

    throw StateError(
      'No se pudo abrir el archivo: ${song.data}${lastError != null ? ' -> $lastError' : ''}',
    );
  }

  Song _effectiveSongAt(int index) => _queue[index];

  Future<void> toggleShuffle() async {
    _shuffleEnabled = !_shuffleEnabled;
    _rebuildShuffleOrder(startIndex: _queueIndex);
    _broadcastState();
  }

  void _rebuildShuffleOrder({required int startIndex}) {
    _shuffleOrder
      ..clear()
      ..addAll(List<int>.generate(_queue.length, (i) => i));
    if (_shuffleOrder.isEmpty) {
      _shufflePosition = 0;
      return;
    }
    _shuffleOrder.shuffle();
    final currentPos = _shuffleOrder.indexOf(startIndex);
    if (currentPos >= 0) {
      _shufflePosition = currentPos;
    } else {
      _shufflePosition = 0;
      _queueIndex = _shuffleOrder.first;
    }
  }

  void _syncShufflePosition(int queueIndex) {
    final pos = _shuffleOrder.indexOf(queueIndex);
    if (pos >= 0) {
      _shufflePosition = pos;
    } else {
      _rebuildShuffleOrder(startIndex: queueIndex);
    }
  }

  MediaItem _songToMediaItem(Song song) {
    return MediaItem(
      id: song.id.toString(),
      title: song.title,
      artist: song.artist,
      album: song.album,
      duration: song.duration,
      extras: {'data': song.data},
    );
  }

  Future<MediaItem> _songToMediaItemWithArtwork(Song song) async {
    return _songToMediaItem(song).copyWith(
      artUri: await _notificationArtworkUri(song),
    );
  }

  Future<Uri?> _notificationArtworkUri(Song song) async {
    if (kIsWeb) return null;
    if (_artworkUriCache.containsKey(song.id)) {
      return _artworkUriCache[song.id];
    }

    try {
      final bytes = await _audioQuery.queryArtwork(
        song.id,
        ArtworkType.AUDIO,
        format: ArtworkFormat.JPEG,
        size: 800,
        quality: 90,
      );
      if (bytes == null || bytes.isEmpty) {
        final fallback = await _defaultArtworkFile();
        _artworkUriCache[song.id] = fallback.uri;
        return fallback.uri;
      }

      final directory = Directory('${Directory.systemTemp.path}/vyonix_artwork');
      if (!await directory.exists()) {
        await directory.create(recursive: true);
      }

      final file = File('${directory.path}/song_${song.id}.jpg');
      if (!await file.exists() || await file.length() != bytes.length) {
        await file.writeAsBytes(bytes, flush: true);
      }

      final uri = file.uri;
      _artworkUriCache[song.id] = uri;
      return uri;
    } catch (_) {
      final fallback = await _defaultArtworkFile();
      _artworkUriCache[song.id] = fallback.uri;
      return fallback.uri;
    }
  }

  Future<File> _defaultArtworkFile() async {
    final directory = Directory('${Directory.systemTemp.path}/vyonix_artwork');
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }

    final file = File('${directory.path}/default_cover.png');
    if (await file.exists() && await file.length() > 0) {
      return file;
    }

    final profile = AppThemeProfile.vyonix;
    final bytes = await createDefaultArtworkBytes(profile);
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  void _broadcastState([PlaybackEvent? _]) {
    final playing = _player.playing;
    final processingState = const {
      ProcessingState.idle: AudioProcessingState.idle,
      ProcessingState.loading: AudioProcessingState.loading,
      ProcessingState.buffering: AudioProcessingState.buffering,
      ProcessingState.ready: AudioProcessingState.ready,
      ProcessingState.completed: AudioProcessingState.completed,
    }[_player.processingState]!;

    playbackState.add(
      playbackState.value.copyWith(
        controls: [
          MediaControl.skipToPrevious,
          if (playing) MediaControl.pause else MediaControl.play,
          MediaControl.skipToNext,
          MediaControl.stop,
        ],
        systemActions: const {
          MediaAction.seek,
          MediaAction.seekForward,
          MediaAction.seekBackward,
        },
        androidCompactActionIndices: const [0, 1, 2],
        processingState: processingState,
        playing: playing,
        updatePosition: _player.position,
        bufferedPosition: _player.bufferedPosition,
        speed: _player.speed,
        queueIndex: _queueIndex,
        repeatMode: _toAudioRepeatMode(),
        shuffleMode: _shuffleEnabled
            ? AudioServiceShuffleMode.all
            : AudioServiceShuffleMode.none,
      ),
    );
  }

  AudioServiceRepeatMode _toAudioRepeatMode() {
    return switch (_repeatMode) {
      PlaybackRepeatMode.off => AudioServiceRepeatMode.none,
      PlaybackRepeatMode.all => AudioServiceRepeatMode.all,
      PlaybackRepeatMode.one => AudioServiceRepeatMode.one,
    };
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
  Future<void> skipToPrevious() async {
    if (_queue.isEmpty) return;

    if (_player.position.inSeconds > 3) {
      await _player.seek(Duration.zero);
      return;
    }

    if (_shuffleEnabled && _shuffleOrder.isNotEmpty) {
      if (_shufflePosition <= 0) {
        if (_repeatMode == PlaybackRepeatMode.all) {
          _shufflePosition = _shuffleOrder.length - 1;
        } else {
          await _player.seek(Duration.zero);
          return;
        }
      } else {
        _shufflePosition--;
      }
      _queueIndex = _shuffleOrder[_shufflePosition];
      await _loadCurrent();
      return;
    }

    if (_queueIndex <= 0) {
      if (_repeatMode == PlaybackRepeatMode.all) {
        _queueIndex = _queue.length - 1;
      } else {
        await _player.seek(Duration.zero);
        return;
      }
    } else {
      _queueIndex--;
    }

    await _loadCurrent();
  }

  @override
  Future<void> skipToNext() async {
    if (_queue.isEmpty) return;

    if (_shuffleEnabled && _shuffleOrder.isNotEmpty) {
      if (_shufflePosition >= _shuffleOrder.length - 1) {
        if (_repeatMode == PlaybackRepeatMode.all) {
          _shufflePosition = 0;
        } else if (_repeatMode == PlaybackRepeatMode.one) {
          await _player.seek(Duration.zero);
          await _player.play();
          return;
        } else {
          await pause();
          return;
        }
      } else {
        _shufflePosition++;
      }
      _queueIndex = _shuffleOrder[_shufflePosition];
    } else if (_queueIndex >= _queue.length - 1) {
      if (_repeatMode == PlaybackRepeatMode.all) {
        _queueIndex = 0;
      } else if (_repeatMode == PlaybackRepeatMode.one) {
        await _player.seek(Duration.zero);
        await _player.play();
        return;
      } else {
        await pause();
        return;
      }
    } else {
      _queueIndex++;
    }

    await _loadCurrent();
  }

  @override
  Future<void> skipToQueueItem(int index) => playQueueIndex(index);

  Future<void> cycleRepeatMode() async {
    _repeatMode = switch (_repeatMode) {
      PlaybackRepeatMode.off => PlaybackRepeatMode.all,
      PlaybackRepeatMode.all => PlaybackRepeatMode.one,
      PlaybackRepeatMode.one => PlaybackRepeatMode.off,
    };
    _broadcastState();
  }

  Future<void> setPlaybackRepeatMode(PlaybackRepeatMode mode) async {
    _repeatMode = mode;
    _broadcastState();
  }

  Song? get currentSong {
    if (_queue.isEmpty || _queueIndex >= _queue.length) return null;
    return _effectiveSongAt(_queueIndex);
  }

  @override
  Future<void> onTaskRemoved() async {
    await stop();
    await super.onTaskRemoved();
  }

  Future<void> dispose() async {
    await _equalizerService.release();
    await _player.dispose();
  }
}
