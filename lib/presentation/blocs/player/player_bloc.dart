// ignore_for_file: prefer_initializing_formals

import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vyonixmusic/data/repositories/recent_repository.dart';
import 'package:vyonixmusic/data/services/audio_handler.dart';
import 'package:vyonixmusic/presentation/blocs/player/player_state.dart';

class PlayerBloc extends Bloc<PlayerEvent, PlayerState> {
  PlayerBloc({
    required VyonixAudioHandler audioHandler,
    required RecentRepository recentRepository,
  })  : _audioHandler = audioHandler,
        _recentRepository = recentRepository,
        super(const PlayerState()) {
    on<PlayerSubscriptionStarted>(_onSubscriptionStarted);
    on<PlayerPlaySong>(_onPlaySong);
    on<PlayerTogglePlayPause>(_onTogglePlayPause);
    on<PlayerSeek>(_onSeek);
    on<PlayerSkipNext>(_onSkipNext);
    on<PlayerSkipPrevious>(_onSkipPrevious);
    on<PlayerPlayQueueIndex>(_onPlayQueueIndex);
    on<PlayerToggleShuffle>(_onToggleShuffle);
    on<PlayerCycleRepeat>(_onCycleRepeat);
    on<PlayerPositionUpdated>(_onPositionUpdated);
    on<PlayerQueueUpdated>(_onQueueUpdated);
  }

  final VyonixAudioHandler _audioHandler;
  final RecentRepository _recentRepository;
  StreamSubscription<PlaybackState>? _playbackSub;
  StreamSubscription<MediaItem?>? _mediaSub;
  StreamSubscription<Duration>? _positionSub;

  Future<void> _onSubscriptionStarted(
    PlayerSubscriptionStarted event,
    Emitter<PlayerState> emit,
  ) async {
    await _playbackSub?.cancel();
    await _mediaSub?.cancel();
    await _positionSub?.cancel();

    _playbackSub = _audioHandler.playbackState.listen((playback) {
      final song = _audioHandler.currentSong;
      add(
        PlayerPositionUpdated(
          position: playback.updatePosition,
          duration: song?.duration ?? Duration.zero,
          buffered: playback.bufferedPosition,
          playing: playback.playing,
        ),
      );
    });

      _mediaSub = _audioHandler.mediaItem.listen((item) {
        final song = _audioHandler.currentSong;
        add(
          PlayerQueueUpdated(
            queue: _audioHandler.playbackQueue,
            queueOrder: _audioHandler.playbackQueueOrder,
            queueIndex: _audioHandler.queueIndex,
            shuffleEnabled: _audioHandler.shuffleEnabled,
            repeatMode: _audioHandler.repeatMode,
            currentSong: song,
          ),
        );
      });

    _positionSub = _audioHandler.player.positionStream.listen((position) {
      final song = _audioHandler.currentSong;
      add(
        PlayerPositionUpdated(
          position: position,
          duration: song?.duration ?? _audioHandler.player.duration ?? Duration.zero,
          buffered: _audioHandler.player.bufferedPosition,
          playing: _audioHandler.player.playing,
        ),
      );
    });
  }

  Future<void> _onPlaySong(
    PlayerPlaySong event,
    Emitter<PlayerState> emit,
  ) async {
    emit(state.copyWith(status: PlayerStatus.loading, errorMessage: null));
    try {
      final queue = event.queue.isNotEmpty ? event.queue : [event.song];
      final index = queue.indexWhere((s) => s.id == event.song.id);
      await _audioHandler.setQueue(
        queue,
        startIndex: index >= 0 ? index : 0,
      );
      await _recentRepository.addRecent(event.song);
      emit(
        state.copyWith(
          status: PlayerStatus.playing,
          currentSong: _audioHandler.currentSong ?? event.song,
          queue: _audioHandler.playbackQueue,
          queueOrder: _audioHandler.playbackQueueOrder,
          queueIndex: _audioHandler.queueIndex,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          status: PlayerStatus.error,
          errorMessage: e.toString(),
        ),
      );
    }
  }

  Future<void> _onTogglePlayPause(
    PlayerTogglePlayPause event,
    Emitter<PlayerState> emit,
  ) async {
    if (_audioHandler.player.playing) {
      await _audioHandler.pause();
    emit(state.copyWith(status: PlayerStatus.paused));
    } else {
      await _audioHandler.play();
    emit(state.copyWith(status: PlayerStatus.playing));
    }
  }

  Future<void> _onSeek(
    PlayerSeek event,
    Emitter<PlayerState> emit,
  ) async {
    await _audioHandler.seek(event.position);
    emit(state.copyWith(position: event.position));
  }

  Future<void> _onSkipNext(
    PlayerSkipNext event,
    Emitter<PlayerState> emit,
  ) async {
    await _audioHandler.skipToNext();
    _emitQueueState(emit);
    final song = _audioHandler.currentSong;
    if (song != null) {
      await _recentRepository.addRecent(song);
    }
  }

  Future<void> _onSkipPrevious(
    PlayerSkipPrevious event,
    Emitter<PlayerState> emit,
  ) async {
    await _audioHandler.skipToPrevious();
    _emitQueueState(emit);
  }

  Future<void> _onPlayQueueIndex(
    PlayerPlayQueueIndex event,
    Emitter<PlayerState> emit,
  ) async {
    await _audioHandler.playQueueIndex(event.index);
    _emitQueueState(emit);
    final song = _audioHandler.currentSong;
    if (song != null) {
      await _recentRepository.addRecent(song);
    }
  }

  Future<void> _onToggleShuffle(
    PlayerToggleShuffle event,
    Emitter<PlayerState> emit,
  ) async {
    await _audioHandler.toggleShuffle();
    _emitQueueState(emit);
  }

  Future<void> _onCycleRepeat(
    PlayerCycleRepeat event,
    Emitter<PlayerState> emit,
  ) async {
    await _audioHandler.cycleRepeatMode();
    emit(state.copyWith(repeatMode: _audioHandler.repeatMode));
  }

  void _onPositionUpdated(
    PlayerPositionUpdated event,
    Emitter<PlayerState> emit,
  ) {
    emit(
      state.copyWith(
        position: event.position,
        duration: event.duration,
        buffered: event.buffered,
        status: event.playing ? PlayerStatus.playing : PlayerStatus.paused,
      ),
    );
  }

  void _onQueueUpdated(
    PlayerQueueUpdated event,
    Emitter<PlayerState> emit,
  ) {
    emit(
      state.copyWith(
        currentSong: event.currentSong,
        queue: event.queue,
        queueOrder: event.queueOrder,
        queueIndex: event.queueIndex,
        shuffleEnabled: event.shuffleEnabled,
        repeatMode: event.repeatMode,
      ),
      );
  }

  void _emitQueueState(Emitter<PlayerState> emit) {
    emit(
      state.copyWith(
        currentSong: _audioHandler.currentSong,
        queue: _audioHandler.playbackQueue,
        queueOrder: _audioHandler.playbackQueueOrder,
        queueIndex: _audioHandler.queueIndex,
        shuffleEnabled: _audioHandler.shuffleEnabled,
        repeatMode: _audioHandler.repeatMode,
      ),
    );
  }

  @override
  Future<void> close() async {
    await _playbackSub?.cancel();
    await _mediaSub?.cancel();
    await _positionSub?.cancel();
    return super.close();
  }
}
