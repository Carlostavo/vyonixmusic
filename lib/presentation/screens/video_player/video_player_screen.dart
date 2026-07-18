import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:screen_brightness/screen_brightness.dart';
import 'package:vyonixmusic/core/theme/app_colors.dart';
import 'package:vyonixmusic/data/repositories/video_history_repository.dart';

class VideoPlayerScreen extends StatefulWidget {
  const VideoPlayerScreen({
    super.key,
    required this.initialAsset,
    required this.queue,
    required this.historyRepository,
  });

  final AssetEntity initialAsset;
  final List<AssetEntity> queue;
  final VideoHistoryRepository historyRepository;

  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen> {
  static const _pipChannel = MethodChannel('com.example.vyonixmusic/video_pip');

  late final Player _player;
  late final VideoController _videoController;
  final List<StreamSubscription<dynamic>> _subscriptions = [];
  final ValueNotifier<bool> _controlsLocked = ValueNotifier(false);

  List<AssetEntity> _playableAssets = const [];
  int _currentIndex = 0;
  bool _loading = true;
  String? _error;
  double _speed = 1.0;
  double _volume = 1.0;
  double _brightness = 0.5;
  PlaylistMode _repeatMode = PlaylistMode.none;
  BoxFit _fit = BoxFit.contain;
  Tracks _tracks = const Tracks();
  Track _selectedTracks = const Track();
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  int _lastSavedSecond = -1;

  AssetEntity? get _currentAsset =>
      _playableAssets.isEmpty ? null : _playableAssets[_currentIndex];

  @override
  void initState() {
    super.initState();
    MediaKit.ensureInitialized();
    _player = Player(
      configuration: const PlayerConfiguration(
        bufferSize: 32 * 1024 * 1024,
        pitch: false,
      ),
    );
    _videoController = VideoController(_player);
    _bindPlayer();
    unawaited(_initialize());
  }

  void _bindPlayer() {
    _subscriptions
      ..add(_player.stream.position.listen(_onPosition))
      ..add(
        _player.stream.duration.listen((value) {
          _duration = value;
        }),
      )
      ..add(
        _player.stream.volume.listen((value) {
          _volume = (value / 100).clamp(0.0, 1.0);
        }),
      )
      ..add(_player.stream.playlist.listen(_onPlaylistChanged))
      ..add(
        _player.stream.tracks.listen((value) {
          if (mounted) setState(() => _tracks = value);
        }),
      )
      ..add(
        _player.stream.track.listen((value) {
          if (mounted) setState(() => _selectedTracks = value);
        }),
      )
      ..add(
        _player.stream.error.listen((message) {
          if (mounted) setState(() => _error = message);
        }),
      );
  }

  Future<void> _initialize() async {
    try {
      final settings = await Future.wait<dynamic>([
        widget.historyRepository.getSpeed(),
        widget.historyRepository.getRepeatMode(),
        _readBrightness(),
      ]);
      _speed = settings[0] as double;
      final repeatIndex = (settings[1] as int).clamp(
        0,
        PlaylistMode.values.length - 1,
      );
      _repeatMode = PlaylistMode.values[repeatIndex];
      _brightness = settings[2] as double;

      final resolved = await Future.wait(
        widget.queue.map((asset) async {
          final uri = await asset.getMediaUrl();
          return (asset: asset, uri: uri);
        }),
      );
      final playable = resolved.where((entry) => entry.uri != null).toList();
      if (playable.isEmpty) {
        throw StateError('No se pudo abrir ningun video de la cola.');
      }

      _playableAssets = playable.map((entry) => entry.asset).toList();
      final positions = await widget.historyRepository.positionsFor(
        _playableAssets.map((asset) => asset.id),
      );
      final medias = playable.map((entry) {
        final asset = entry.asset;
        final saved = positions[asset.id] ?? Duration.zero;
        final safeStart = saved < asset.videoDuration ? saved : Duration.zero;
        return Media(
          entry.uri!,
          start: safeStart,
          extras: {'assetId': asset.id, 'title': asset.title ?? 'Video'},
        );
      }).toList();
      final requestedIndex = _playableAssets.indexWhere(
        (asset) => asset.id == widget.initialAsset.id,
      );
      _currentIndex = requestedIndex < 0 ? 0 : requestedIndex;

      await _player.setRate(_speed);
      await _player.setPlaylistMode(_repeatMode);
      await _player.open(Playlist(medias, index: _currentIndex), play: true);
      await widget.historyRepository.markPlayed(_currentAsset!.id);
      if (mounted) setState(() => _loading = false);
    } catch (error) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = error.toString();
        });
      }
    }
  }

  Future<double> _readBrightness() async {
    try {
      return await ScreenBrightness.instance.application;
    } catch (_) {
      return 0.5;
    }
  }

  void _onPosition(Duration value) {
    _position = value;
    final second = value.inSeconds;
    if (second > 0 && second ~/ 5 != _lastSavedSecond ~/ 5) {
      _lastSavedSecond = second;
      final asset = _currentAsset;
      if (asset != null) {
        unawaited(
          widget.historyRepository.saveProgress(asset.id, value, _duration),
        );
      }
    }
  }

  void _onPlaylistChanged(Playlist playlist) {
    if (_playableAssets.isEmpty || playlist.index == _currentIndex) return;
    final previous = _currentAsset;
    if (previous != null) {
      unawaited(
        widget.historyRepository.saveProgress(
          previous.id,
          _position,
          _duration,
        ),
      );
    }
    _currentIndex = playlist.index.clamp(0, _playableAssets.length - 1);
    _position = Duration.zero;
    _duration = _currentAsset?.videoDuration ?? Duration.zero;
    _lastSavedSecond = -1;
    final current = _currentAsset;
    if (current != null) {
      unawaited(widget.historyRepository.markPlayed(current.id));
    }
    if (mounted) setState(() {});
  }

  Future<void> _setSpeed(double speed) async {
    await _player.setRate(speed);
    await widget.historyRepository.saveSpeed(speed);
    if (mounted) setState(() => _speed = speed);
  }

  Future<void> _cycleRepeatMode() async {
    final next = switch (_repeatMode) {
      PlaylistMode.none => PlaylistMode.loop,
      PlaylistMode.loop => PlaylistMode.single,
      PlaylistMode.single => PlaylistMode.none,
    };
    await _player.setPlaylistMode(next);
    await widget.historyRepository.saveRepeatMode(next.index);
    if (mounted) setState(() => _repeatMode = next);
  }

  Future<void> _setBrightness(double value) async {
    _brightness = value.clamp(0.05, 1.0);
    try {
      await ScreenBrightness.instance.setApplicationScreenBrightness(
        _brightness,
      );
    } catch (_) {}
  }

  void _cycleFit() {
    setState(() {
      _fit = switch (_fit) {
        BoxFit.contain => BoxFit.cover,
        BoxFit.cover => BoxFit.fill,
        _ => BoxFit.contain,
      };
    });
  }

  Future<void> _enterPictureInPicture() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    final asset = _currentAsset;
    final width = asset?.width ?? 16;
    final height = asset?.height ?? 9;
    try {
      await _pipChannel.invokeMethod<bool>('enter', {
        'width': width,
        'height': height,
      });
    } on PlatformException catch (_) {}
  }

  Future<void> _seekBy(Duration offset) async {
    final current = _player.state.position;
    final duration = _player.state.duration;
    final maximum = duration > Duration.zero
        ? duration.inMilliseconds
        : 0x7FFFFFFF;
    final target = (current.inMilliseconds + offset.inMilliseconds).clamp(
      0,
      maximum,
    );
    await _player.seek(Duration(milliseconds: target));
  }

  Future<void> _showTrackSelector() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF151522),
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
            children: [
              Text(
                'Pistas del video',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              _TrackSection<AudioTrack>(
                title: 'Audio',
                tracks: _tracks.audio,
                selectedId: _selectedTracks.audio.id,
                onSelected: (track) {
                  _player.setAudioTrack(track);
                  Navigator.pop(context);
                },
              ),
              const SizedBox(height: 18),
              _TrackSection<SubtitleTrack>(
                title: 'Subtitulos',
                tracks: _tracks.subtitle,
                selectedId: _selectedTracks.subtitle.id,
                onSelected: (track) {
                  _player.setSubtitleTrack(track);
                  Navigator.pop(context);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: CircularProgressIndicator(color: AppColors.neonCyan),
        ),
      );
    }
    if (_error != null) {
      return Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(backgroundColor: Colors.transparent),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  size: 52,
                  color: AppColors.neonMagenta,
                ),
                const SizedBox(height: 16),
                Text(
                  'No se pudo reproducir el video',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 10),
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ),
      );
    }

    final title = _currentAsset?.title ?? 'Video';
    final controlsTheme = _controlsTheme(title);
    return ValueListenableBuilder<bool>(
      valueListenable: _controlsLocked,
      builder: (context, controlsLocked, _) {
        return PopScope(
          canPop: !controlsLocked,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) _saveCurrentProgress();
          },
          child: Scaffold(
            backgroundColor: Colors.black,
            body: MaterialVideoControlsTheme(
              normal: controlsTheme,
              fullscreen: controlsTheme,
              child: Video(
                controller: _videoController,
                fit: _fit,
                fill: Colors.black,
                filterQuality: FilterQuality.medium,
                controls: _buildVideoControls,
                pauseUponEnteringBackgroundMode: false,
                resumeUponEnteringForegroundMode: false,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildVideoControls(VideoState state) {
    return ValueListenableBuilder<bool>(
      valueListenable: _controlsLocked,
      builder: (context, locked, _) {
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: locked
              ? _LockedVideoControls(
                  key: const ValueKey('locked-video-controls'),
                  onUnlock: () => _setControlsLocked(false),
                )
              : KeyedSubtree(
                  key: const ValueKey('unlocked-video-controls'),
                  child: MaterialVideoControls(state),
                ),
        );
      },
    );
  }

  void _setControlsLocked(bool locked) {
    if (_controlsLocked.value == locked) return;
    _controlsLocked.value = locked;
  }

  MaterialVideoControlsThemeData _controlsTheme(String title) {
    final scheme = Theme.of(context).colorScheme;
    final supportsPip =
        !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    return MaterialVideoControlsThemeData(
      visibleOnMount: true,
      volumeGesture: true,
      brightnessGesture: true,
      seekGesture: true,
      seekOnDoubleTap: true,
      speedUpOnLongPress: true,
      gesturesEnabledWhileControlsVisible: true,
      seekOnDoubleTapBackwardDuration: const Duration(seconds: 10),
      seekOnDoubleTapForwardDuration: const Duration(seconds: 10),
      controlsHoverDuration: const Duration(seconds: 3),
      controlsTransitionDuration: const Duration(milliseconds: 220),
      backdropColor: Colors.black.withValues(alpha: 0.48),
      initialVolume: _volume,
      onVolumeChanged: (value) => unawaited(_player.setVolume(value * 100)),
      initialBrightness: _brightness,
      onBrightnessChanged: (value) => unawaited(_setBrightness(value)),
      onBrightnessReset: () => unawaited(
        ScreenBrightness.instance.resetApplicationScreenBrightness(),
      ),
      bufferingIndicatorBuilder: (_) => const CircularProgressIndicator(
        color: AppColors.neonCyan,
        strokeWidth: 3,
      ),
      volumeIndicatorBuilder: (context, value) =>
          _GestureIndicator(icon: Icons.volume_up_rounded, value: value),
      brightnessIndicatorBuilder: (context, value) =>
          _GestureIndicator(icon: Icons.brightness_6_rounded, value: value),
      seekIndicatorBuilder: (context, value) => _SeekIndicator(value: value),
      speedUpIndicatorBuilder: (context, value) => _CenterLabel(
        icon: Icons.fast_forward_rounded,
        label: '${value.toStringAsFixed(1)}x',
      ),
      topButtonBar: [
        Expanded(
          child: _VideoTopBar(
            title: title,
            speed: _speed,
            fitLabel: _fitLabel,
            fitIcon: _fitIcon,
            supportsPip: supportsPip,
            onBack: () => Navigator.maybePop(context),
            onSpeedSelected: _setSpeed,
            onTracks: _showTrackSelector,
            onFit: _cycleFit,
            onPip: _enterPictureInPicture,
            onLock: () => _setControlsLocked(true),
          ),
        ),
      ],
      topButtonBarMargin: const EdgeInsets.fromLTRB(10, 22, 10, 4),
      primaryButtonBar: [
        _VideoPrimaryControls(
          player: _player,
          hasQueue: _playableAssets.length > 1,
          onSeekBackward: () => _seekBy(const Duration(seconds: -10)),
          onSeekForward: () => _seekBy(const Duration(seconds: 10)),
        ),
      ],
      bottomButtonBar: [
        Expanded(
          child: _VideoBottomBar(
            repeatLabel: _repeatLabel,
            repeatIcon: _repeatIcon,
            repeatColor: _repeatColor(scheme),
            onRepeat: _cycleRepeatMode,
          ),
        ),
      ],
      bottomButtonBarMargin: const EdgeInsets.fromLTRB(14, 0, 10, 20),
      buttonBarHeight: 68,
      buttonBarButtonSize: 23,
      seekBarMargin: const EdgeInsets.fromLTRB(16, 0, 16, 0),
      seekBarHeight: 3,
      seekBarContainerHeight: 26,
      seekBarColor: Colors.white24,
      seekBarBufferColor: Colors.white38,
      seekBarPositionColor: scheme.secondary,
      seekBarThumbColor: scheme.secondary,
      seekBarThumbSize: 13,
      shiftSubtitlesOnControlsVisibilityChange: true,
    );
  }

  String get _fitLabel => switch (_fit) {
    BoxFit.contain => 'Ajustar a pantalla',
    BoxFit.cover => 'Llenar pantalla',
    _ => 'Estirar video',
  };

  IconData get _fitIcon => switch (_fit) {
    BoxFit.contain => Icons.fit_screen_rounded,
    BoxFit.cover => Icons.crop_free_rounded,
    _ => Icons.aspect_ratio_rounded,
  };

  String get _repeatLabel => switch (_repeatMode) {
    PlaylistMode.none => 'Repeticion desactivada',
    PlaylistMode.loop => 'Repetir cola',
    PlaylistMode.single => 'Repetir video',
  };

  IconData get _repeatIcon => _repeatMode == PlaylistMode.single
      ? Icons.repeat_one_rounded
      : Icons.repeat_rounded;

  Color _repeatColor(ColorScheme scheme) =>
      _repeatMode == PlaylistMode.none ? Colors.white70 : scheme.secondary;

  void _saveCurrentProgress() {
    final asset = _currentAsset;
    if (asset == null) return;
    unawaited(
      widget.historyRepository.saveProgress(asset.id, _position, _duration),
    );
  }

  @override
  void dispose() {
    _saveCurrentProgress();
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    unawaited(ScreenBrightness.instance.resetApplicationScreenBrightness());
    unawaited(_player.dispose());
    _controlsLocked.dispose();
    super.dispose();
  }
}

class _SpeedMenu extends StatelessWidget {
  const _SpeedMenu({required this.speed, required this.onSelected});

  final double speed;
  final ValueChanged<double> onSelected;

  static const _speeds = [0.5, 0.75, 1.0, 1.25, 1.5, 2.0];

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<double>(
      tooltip: 'Velocidad de reproduccion',
      initialValue: speed,
      onSelected: onSelected,
      color: const Color(0xFF171724),
      itemBuilder: (context) => _speeds
          .map(
            (value) => PopupMenuItem<double>(
              value: value,
              child: Row(
                children: [
                  Icon(
                    value == speed
                        ? Icons.check_circle_rounded
                        : Icons.speed_rounded,
                    color: value == speed
                        ? Theme.of(context).colorScheme.secondary
                        : Colors.white60,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Text('${value.toStringAsFixed(value == 1 ? 0 : 2)}x'),
                ],
              ),
            ),
          )
          .toList(),
      child: Container(
        height: 40,
        constraints: const BoxConstraints(minWidth: 48),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: const Color(0xB31A1A28),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white24),
        ),
        child: Text(
          '${speed.toStringAsFixed(speed == 1 ? 0 : 2)}x',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _VideoTopBar extends StatelessWidget {
  const _VideoTopBar({
    required this.title,
    required this.speed,
    required this.fitLabel,
    required this.fitIcon,
    required this.supportsPip,
    required this.onBack,
    required this.onSpeedSelected,
    required this.onTracks,
    required this.onFit,
    required this.onPip,
    required this.onLock,
  });

  final String title;
  final double speed;
  final String fitLabel;
  final IconData fitIcon;
  final bool supportsPip;
  final VoidCallback onBack;
  final ValueChanged<double> onSpeedSelected;
  final VoidCallback onTracks;
  final VoidCallback onFit;
  final VoidCallback onPip;
  final VoidCallback onLock;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _ControlSurface(
          tooltip: 'Volver',
          icon: Icons.arrow_back_rounded,
          onPressed: onBack,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 8),
        _ControlSurface(
          tooltip: 'Bloquear controles',
          icon: Icons.lock_outline_rounded,
          onPressed: onLock,
        ),
        const SizedBox(width: 6),
        _SpeedMenu(speed: speed, onSelected: onSpeedSelected),
        const SizedBox(width: 6),
        PopupMenuButton<_VideoOption>(
          tooltip: 'Mas opciones',
          color: const Color(0xFF171724),
          onSelected: (option) {
            switch (option) {
              case _VideoOption.tracks:
                onTracks();
              case _VideoOption.fit:
                onFit();
              case _VideoOption.pip:
                onPip();
            }
          },
          itemBuilder: (context) => [
            const PopupMenuItem(
              value: _VideoOption.tracks,
              child: _VideoMenuItem(
                icon: Icons.subtitles_rounded,
                label: 'Audio y subtitulos',
              ),
            ),
            PopupMenuItem(
              value: _VideoOption.fit,
              child: _VideoMenuItem(icon: fitIcon, label: fitLabel),
            ),
            if (supportsPip)
              const PopupMenuItem(
                value: _VideoOption.pip,
                child: _VideoMenuItem(
                  icon: Icons.picture_in_picture_alt_rounded,
                  label: 'Reproductor flotante',
                ),
              ),
          ],
          child: const _ControlSurfaceVisual(icon: Icons.more_vert_rounded),
        ),
      ],
    );
  }
}

enum _VideoOption { tracks, fit, pip }

class _LockedVideoControls extends StatelessWidget {
  const _LockedVideoControls({super.key, required this.onUnlock});

  final VoidCallback onUnlock;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Controles bloqueados',
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {},
        onDoubleTap: () {},
        onLongPress: () {},
        onHorizontalDragStart: (_) {},
        onVerticalDragStart: (_) {},
        child: SafeArea(
          minimum: const EdgeInsets.all(14),
          child: Align(
            alignment: Alignment.centerRight,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onUnlock,
                borderRadius: BorderRadius.circular(18),
                child: Ink(
                  width: 52,
                  height: 64,
                  decoration: BoxDecoration(
                    color: const Color(0xD9181825),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.neonCyan, width: 1.2),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x5900E5FF),
                        blurRadius: 18,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.lock_rounded,
                    color: AppColors.neonCyan,
                    size: 25,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _VideoMenuItem extends StatelessWidget {
  const _VideoMenuItem({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 21, color: Theme.of(context).colorScheme.secondary),
        const SizedBox(width: 12),
        Text(label),
      ],
    );
  }
}

class _VideoPrimaryControls extends StatelessWidget {
  const _VideoPrimaryControls({
    required this.player,
    required this.hasQueue,
    required this.onSeekBackward,
    required this.onSeekForward,
  });

  final Player player;
  final bool hasQueue;
  final VoidCallback onSeekBackward;
  final VoidCallback onSeekForward;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0x7312121E),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _RoundPlayerButton(
            tooltip: 'Video anterior',
            icon: Icons.skip_previous_rounded,
            onPressed: hasQueue ? player.previous : null,
            compact: true,
          ),
          _RoundPlayerButton(
            tooltip: 'Retroceder 10 segundos',
            icon: Icons.replay_10_rounded,
            onPressed: onSeekBackward,
          ),
          const SizedBox(width: 5),
          const _PrimaryPlayButton(),
          const SizedBox(width: 5),
          _RoundPlayerButton(
            tooltip: 'Avanzar 10 segundos',
            icon: Icons.forward_10_rounded,
            onPressed: onSeekForward,
          ),
          _RoundPlayerButton(
            tooltip: 'Siguiente video',
            icon: Icons.skip_next_rounded,
            onPressed: hasQueue ? player.next : null,
            compact: true,
          ),
        ],
      ),
    );
  }
}

class _PrimaryPlayButton extends StatelessWidget {
  const _PrimaryPlayButton();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 58,
      height: 58,
      decoration: BoxDecoration(
        gradient: AppColors.neonAccent,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Theme.of(
              context,
            ).colorScheme.secondary.withValues(alpha: 0.36),
            blurRadius: 18,
            spreadRadius: 1,
          ),
        ],
      ),
      child: const MaterialPlayOrPauseButton(iconSize: 31),
    );
  }
}

class _RoundPlayerButton extends StatelessWidget {
  const _RoundPlayerButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    this.compact = false,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final size = compact ? 36.0 : 42.0;
    return SizedBox.square(
      dimension: size,
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        padding: EdgeInsets.zero,
        iconSize: compact ? 21 : 23,
        color: Colors.white,
        disabledColor: Colors.white24,
        icon: Icon(icon),
      ),
    );
  }
}

class _VideoBottomBar extends StatelessWidget {
  const _VideoBottomBar({
    required this.repeatLabel,
    required this.repeatIcon,
    required this.repeatColor,
    required this.onRepeat,
  });

  final String repeatLabel;
  final IconData repeatIcon;
  final Color repeatColor;
  final VoidCallback onRepeat;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const MaterialPositionIndicator(
          style: TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const Spacer(),
        _ControlSurface(
          tooltip: repeatLabel,
          icon: repeatIcon,
          iconColor: repeatColor,
          onPressed: onRepeat,
          size: 36,
        ),
        const SizedBox(width: 6),
        const SizedBox.square(
          dimension: 36,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Color(0xB31A1A28),
              shape: BoxShape.circle,
            ),
            child: MaterialFullscreenButton(iconSize: 22),
          ),
        ),
      ],
    );
  }
}

class _ControlSurface extends StatelessWidget {
  const _ControlSurface({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    this.iconColor = Colors.white,
    this.size = 40,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;
  final Color iconColor;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        padding: EdgeInsets.zero,
        icon: _ControlSurfaceVisual(icon: icon, iconColor: iconColor),
      ),
    );
  }
}

class _ControlSurfaceVisual extends StatelessWidget {
  const _ControlSurfaceVisual({
    required this.icon,
    this.iconColor = Colors.white,
  });

  final IconData icon;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: const Color(0xB31A1A28),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white24),
      ),
      child: Icon(icon, size: 20, color: iconColor),
    );
  }
}

class _TrackSection<T extends Object> extends StatelessWidget {
  const _TrackSection({
    required this.title,
    required this.tracks,
    required this.selectedId,
    required this.onSelected,
  });

  final String title;
  final List<T> tracks;
  final String selectedId;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: Theme.of(context).colorScheme.secondary,
          ),
        ),
        const SizedBox(height: 8),
        for (final track in tracks)
          _TrackTile<T>(
            track: track,
            selectedId: selectedId,
            onSelected: onSelected,
          ),
      ],
    );
  }
}

class _TrackTile<T extends Object> extends StatelessWidget {
  const _TrackTile({
    required this.track,
    required this.selectedId,
    required this.onSelected,
  });

  final T track;
  final String selectedId;
  final ValueChanged<T> onSelected;

  String get _id => switch (track) {
    AudioTrack value => value.id,
    SubtitleTrack value => value.id,
    _ => '',
  };

  String get _label {
    final (title, language) = switch (track) {
      AudioTrack value => (value.title, value.language),
      SubtitleTrack value => (value.title, value.language),
      _ => (null, null),
    };
    if (_id == 'auto') return 'Automatico';
    if (_id == 'no') return 'Desactivado';
    return title ?? language ?? 'Pista $_id';
  }

  @override
  Widget build(BuildContext context) {
    final selected = _id == selectedId;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        selected ? Icons.radio_button_checked : Icons.radio_button_off,
        color: selected
            ? Theme.of(context).colorScheme.secondary
            : Colors.white54,
      ),
      title: Text(_label),
      onTap: () => onSelected(track),
    );
  }
}

class _GestureIndicator extends StatelessWidget {
  const _GestureIndicator({required this.icon, required this.value});

  final IconData icon;
  final double value;

  @override
  Widget build(BuildContext context) {
    return _CenterPanel(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 28),
          const SizedBox(height: 10),
          SizedBox(
            width: 100,
            child: LinearProgressIndicator(
              value: value.clamp(0.0, 1.0),
              minHeight: 5,
              borderRadius: BorderRadius.circular(99),
              color: Theme.of(context).colorScheme.secondary,
              backgroundColor: Colors.white24,
            ),
          ),
        ],
      ),
    );
  }
}

class _SeekIndicator extends StatelessWidget {
  const _SeekIndicator({required this.value});

  final Duration value;

  @override
  Widget build(BuildContext context) {
    final forward = !value.isNegative;
    return _CenterLabel(
      icon: forward ? Icons.fast_forward_rounded : Icons.fast_rewind_rounded,
      label: '${forward ? '+' : '-'}${value.inSeconds.abs()} s',
    );
  }
}

class _CenterLabel extends StatelessWidget {
  const _CenterLabel({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return _CenterPanel(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 28),
          const SizedBox(width: 10),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _CenterPanel extends StatelessWidget {
  const _CenterPanel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xE6171724),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white24),
      ),
      child: child,
    );
  }
}
