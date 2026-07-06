import 'package:equatable/equatable.dart';
import 'package:vyonixmusic/data/models/playback_mode.dart';
import 'package:vyonixmusic/data/models/song.dart';

enum PlayerStatus { idle, loading, playing, paused, error }

class PlayerState extends Equatable {
  const PlayerState({
    this.status = PlayerStatus.idle,
    this.currentSong,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.buffered = Duration.zero,
    this.shuffleEnabled = false,
    this.repeatMode = PlaybackRepeatMode.off,
    this.queue = const [],
    this.queueOrder = const [],
    this.queueIndex = 0,
    this.errorMessage,
  });

  final PlayerStatus status;
  final Song? currentSong;
  final Duration position;
  final Duration duration;
  final Duration buffered;
  final bool shuffleEnabled;
  final PlaybackRepeatMode repeatMode;
  final List<Song> queue;
  final List<int> queueOrder;
  final int queueIndex;
  final String? errorMessage;

  bool get hasTrack => currentSong != null;

  double get progress {
    if (duration.inMilliseconds <= 0) return 0;
    return (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0);
  }

  PlayerState copyWith({
    PlayerStatus? status,
    Song? currentSong,
    Duration? position,
    Duration? duration,
    Duration? buffered,
    bool? shuffleEnabled,
    PlaybackRepeatMode? repeatMode,
    List<Song>? queue,
    List<int>? queueOrder,
    int? queueIndex,
    String? errorMessage,
  }) {
    return PlayerState(
      status: status ?? this.status,
      currentSong: currentSong ?? this.currentSong,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      buffered: buffered ?? this.buffered,
      shuffleEnabled: shuffleEnabled ?? this.shuffleEnabled,
      repeatMode: repeatMode ?? this.repeatMode,
      queue: queue ?? this.queue,
      queueOrder: queueOrder ?? this.queueOrder,
      queueIndex: queueIndex ?? this.queueIndex,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [
        status,
        currentSong,
        position,
        duration,
        buffered,
        shuffleEnabled,
        repeatMode,
        queue,
        queueOrder,
        queueIndex,
        errorMessage,
      ];
}

abstract class PlayerEvent extends Equatable {
  const PlayerEvent();

  @override
  List<Object?> get props => [];
}

class PlayerSubscriptionStarted extends PlayerEvent {
  const PlayerSubscriptionStarted();
}

class PlayerPlaySong extends PlayerEvent {
  const PlayerPlaySong(this.song, {this.queue = const []});

  final Song song;
  final List<Song> queue;

  @override
  List<Object?> get props => [song, queue];
}

class PlayerTogglePlayPause extends PlayerEvent {
  const PlayerTogglePlayPause();
}

class PlayerSeek extends PlayerEvent {
  const PlayerSeek(this.position);

  final Duration position;

  @override
  List<Object?> get props => [position];
}

class PlayerSkipNext extends PlayerEvent {
  const PlayerSkipNext();
}

class PlayerSkipPrevious extends PlayerEvent {
  const PlayerSkipPrevious();
}

class PlayerPlayQueueIndex extends PlayerEvent {
  const PlayerPlayQueueIndex(this.index);

  final int index;

  @override
  List<Object?> get props => [index];
}

class PlayerToggleShuffle extends PlayerEvent {
  const PlayerToggleShuffle();
}

class PlayerCycleRepeat extends PlayerEvent {
  const PlayerCycleRepeat();
}

class PlayerPositionUpdated extends PlayerEvent {
  const PlayerPositionUpdated({
    required this.position,
    required this.duration,
    required this.buffered,
    required this.playing,
  });

  final Duration position;
  final Duration duration;
  final Duration buffered;
  final bool playing;

  @override
  List<Object?> get props => [position, duration, buffered, playing];
}

class PlayerQueueUpdated extends PlayerEvent {
  const PlayerQueueUpdated({
    required this.queue,
    required this.queueOrder,
    required this.queueIndex,
    required this.shuffleEnabled,
    required this.repeatMode,
    this.currentSong,
  });

  final List<Song> queue;
  final List<int> queueOrder;
  final int queueIndex;
  final bool shuffleEnabled;
  final PlaybackRepeatMode repeatMode;
  final Song? currentSong;

  @override
  List<Object?> get props =>
      [queue, queueOrder, queueIndex, shuffleEnabled, repeatMode, currentSong];
}
