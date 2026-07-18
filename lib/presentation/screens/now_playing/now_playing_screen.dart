import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:palette_generator/palette_generator.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';
import 'package:vyonixmusic/core/theme/app_colors.dart';
import 'package:vyonixmusic/data/models/playback_mode.dart';
import 'package:vyonixmusic/data/repositories/library_repository.dart';
import 'package:vyonixmusic/data/repositories/lyrics_repository.dart';
import 'package:vyonixmusic/presentation/blocs/player/player_bloc.dart';
import 'package:vyonixmusic/presentation/blocs/player/player_state.dart';
import 'package:vyonixmusic/presentation/blocs/theme/theme_bloc.dart';
import 'package:vyonixmusic/presentation/screens/equalizer/equalizer_screen.dart';
import 'package:vyonixmusic/presentation/widgets/album_art_widget.dart';
import 'package:vyonixmusic/presentation/widgets/custom_progress_slider.dart';
import 'package:vyonixmusic/presentation/widgets/player_controls.dart';
import 'package:vyonixmusic/presentation/widgets/queue_bottom_sheet.dart';

class NowPlayingScreen extends StatefulWidget {
  const NowPlayingScreen({super.key});

  @override
  State<NowPlayingScreen> createState() => _NowPlayingScreenState();
}

class _NowPlayingScreenState extends State<NowPlayingScreen> {
  Uint8List? _artwork;
  LyricResult _lyrics = const LyricResult.none();
  List<Color> _gradientColors = [
    AppColors.neonPurple,
    AppColors.backgroundDeep,
  ];
  double _sheetOffsetY = 0;
  bool _showLyrics = false;

  int? _lastSongId;

  @override
  void initState() {
    super.initState();
    _loadCurrentArtwork();
  }

  Future<void> _loadCurrentArtwork() async {
    final playerBloc = context.read<PlayerBloc>();
    final libraryRepository = context.read<LibraryRepository>();
    final themeProfile = context.read<ThemeBloc>().state.profile;
    final song = playerBloc.state.currentSong;
    if (song == null) return;

    final bytes = song.isOnline
        ? null
        : await libraryRepository.getArtwork(song.id);
    if (!mounted) return;

    setState(() => _artwork = bytes);
    final lyrics = await context.read<LyricsRepository>().loadLyrics(song);
    if (!mounted) return;
    setState(() => _lyrics = lyrics);

    final ImageProvider? paletteImage = bytes != null
        ? MemoryImage(bytes)
        : song.artworkUri?.isNotEmpty == true
        ? NetworkImage(song.artworkUri!)
        : null;
    if (paletteImage != null && themeProfile.useArtworkGradient) {
      try {
        final palette = await PaletteGenerator.fromImageProvider(
          paletteImage,
          maximumColorCount: 8,
        );
        final colors = [
          palette.vibrantColor?.color ?? AppColors.neonPurple,
          palette.darkVibrantColor?.color ?? AppColors.backgroundDeep,
          palette.dominantColor?.color ?? AppColors.neonMagenta,
        ];
        if (mounted) setState(() => _gradientColors = colors);
      } catch (_) {
        if (mounted) {
          setState(() {
            _gradientColors = [
              themeProfile.primary,
              themeProfile.background,
              themeProfile.tertiary,
            ];
          });
        }
      }
    } else {
      setState(() {
        _gradientColors = [
          themeProfile.primary,
          themeProfile.background,
          themeProfile.tertiary,
        ];
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<PlayerBloc, PlayerState>(
      listenWhen: (prev, curr) =>
          prev.currentSong?.id != curr.currentSong?.id ||
          prev.status != curr.status,
      buildWhen: (prev, curr) =>
          prev.currentSong?.id != curr.currentSong?.id ||
          prev.status != curr.status ||
          prev.duration != curr.duration ||
          prev.shuffleEnabled != curr.shuffleEnabled ||
          prev.repeatMode != curr.repeatMode,
      listener: (context, state) {
        final songId = state.currentSong?.id;
        if (songId != null && songId != _lastSongId) {
          _lastSongId = songId;
          _showLyrics = false;
          _loadCurrentArtwork();
        }
      },
      builder: (context, state) {
        final themeProfile = context.watch<ThemeBloc>().state.profile;
        final song = state.currentSong;
        if (song == null) {
          return const Scaffold(
            body: Center(child: Text('No hay reproducción activa')),
          );
        }

        final screenHeight = MediaQuery.sizeOf(context).height;
        final maxDrag = screenHeight * 0.1;
        final revealT = (1 - (_sheetOffsetY / maxDrag)).clamp(0.0, 1.0);
        final panelScale = 1 - (_sheetOffsetY / screenHeight) * 0.03;
        final panelOpacity = 1 - (_sheetOffsetY / maxDrag) * 0.08;

        return Scaffold(
          backgroundColor: Colors.transparent,
          body: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onVerticalDragUpdate: (details) {
              final nextOffset = (_sheetOffsetY + details.delta.dy).clamp(
                0.0,
                maxDrag,
              );
              setState(() {
                _sheetOffsetY = nextOffset;
              });
            },
            onVerticalDragEnd: (details) {
              final closeVelocity = details.primaryVelocity ?? 0;
              final shouldClose =
                  _sheetOffsetY > maxDrag * 0.6 || closeVelocity > 700;
              if (shouldClose) {
                final navigator = Navigator.of(context);
                setState(() => _sheetOffsetY = maxDrag);
                Future<void>.delayed(const Duration(milliseconds: 110), () {
                  if (mounted) navigator.pop();
                });
              } else {
                setState(() => _sheetOffsetY = 0);
              }
            },
            child: AnimatedSlide(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              offset: Offset(0, _sheetOffsetY / screenHeight),
              child: AnimatedScale(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                scale: panelScale,
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 180),
                  opacity: panelOpacity.clamp(0.86, 1.0),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 700),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              (themeProfile.useArtworkGradient
                                      ? _gradientColors.first
                                      : themeProfile.primary)
                                  .withValues(alpha: 0.55 * revealT),
                              themeProfile.background,
                              (themeProfile.useArtworkGradient
                                      ? _gradientColors.last
                                      : themeProfile.tertiary)
                                  .withValues(alpha: 0.35 * revealT),
                            ],
                          ),
                        ),
                      ),
                      BackdropFilter(
                        filter: ImageFilter.blur(
                          sigmaX: 40 * revealT,
                          sigmaY: 40 * revealT,
                        ),
                        child: Container(
                          color: Colors.black.withValues(alpha: 0.25 * revealT),
                        ),
                      ),
                      SafeArea(
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(
                            18,
                            10,
                            18,
                            18 + (_sheetOffsetY * 0.25),
                          ),
                          child: Column(
                            children: [
                              _NowPlayingHeader(
                                album: song.album,
                                onClose: () => Navigator.pop(context),
                                onEqualizer: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => const EqualizerScreen(),
                                    ),
                                  );
                                },
                                onQueue: () => QueueBottomSheet.show(context),
                              ),
                              Expanded(
                                child: LayoutBuilder(
                                  builder: (context, constraints) {
                                    final width = MediaQuery.sizeOf(
                                      context,
                                    ).width;
                                    final artSize = _showLyrics
                                        ? (width * 0.88).clamp(320.0, 520.0)
                                        : (width * 0.62).clamp(196.0, 300.0);

                                    return Column(
                                      children: [
                                        SizedBox(height: _showLyrics ? 8 : 14),
                                        _AlbumHeroFrame(
                                          size: artSize,
                                          primary: themeProfile.primary,
                                          secondary: themeProfile.secondary,
                                          isPlaying:
                                              state.status ==
                                              PlayerStatus.playing,
                                          onTap: () {
                                            setState(() {
                                              _showLyrics = !_showLyrics;
                                            });
                                          },
                                          child: AnimatedSwitcher(
                                            duration: const Duration(
                                              milliseconds: 280,
                                            ),
                                            switchInCurve: Curves.easeOutCubic,
                                            switchOutCurve: Curves.easeInCubic,
                                            child: _showLyrics
                                                ? _LyricsPanel(
                                                    key: const ValueKey(
                                                      'lyrics',
                                                    ),
                                                    lyrics: _lyrics,
                                                  )
                                                : AlbumArtWidget(
                                                    key: const ValueKey('art'),
                                                    songId: song.id,
                                                    artwork: _artwork,
                                                    artworkUri: song.artworkUri,
                                                    size: artSize,
                                                    borderRadius: 30,
                                                    elevated: true,
                                                    animate: false,
                                                  ),
                                          ),
                                        ).animate().fadeIn(duration: 350.ms),
                                        if (!_showLyrics) ...[
                                          const SizedBox(height: 18),
                                          _CompactTrackInfo(
                                            title: song.title,
                                            artist: song.artist,
                                          ),
                                          const Spacer(),
                                        ] else ...[
                                          const SizedBox(height: 10),
                                          const Spacer(),
                                        ],
                                        const _ReactiveControlDeck(),
                                      ],
                                    );
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _NowPlayingHeader extends StatelessWidget {
  const _NowPlayingHeader({
    required this.album,
    required this.onClose,
    required this.onEqualizer,
    required this.onQueue,
  });

  final String album;
  final VoidCallback onClose;
  final VoidCallback onEqualizer;
  final VoidCallback onQueue;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.13)),
      ),
      child: Row(
        children: [
          _HeaderIconButton(
            icon: Icons.keyboard_arrow_down_rounded,
            onTap: onClose,
          ),
          Expanded(
            child: Column(
              children: [
                Text(
                  'PLAYING NOW',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: scheme.secondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  album,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
          ),
          _HeaderIconButton(icon: Icons.graphic_eq_rounded, onTap: onEqualizer),
          const SizedBox(width: 6),
          _HeaderIconButton(icon: Icons.queue_music_rounded, onTap: onQueue),
        ],
      ),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.08),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 42,
          height: 42,
          child: Icon(icon, color: Colors.white, size: 24),
        ),
      ),
    );
  }
}

class _AlbumHeroFrame extends StatelessWidget {
  const _AlbumHeroFrame({
    required this.size,
    required this.primary,
    required this.secondary,
    required this.isPlaying,
    required this.onTap,
    required this.child,
  });

  final double size;
  final Color primary;
  final Color secondary;
  final bool isPlaying;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 350),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(42),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white.withValues(alpha: 0.18),
              Colors.white.withValues(alpha: 0.04),
            ],
          ),
          border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
          boxShadow: [
            BoxShadow(
              color: primary.withValues(alpha: isPlaying ? 0.38 : 0.18),
              blurRadius: isPlaying ? 46 : 28,
              offset: const Offset(0, 20),
            ),
            BoxShadow(
              color: secondary.withValues(alpha: isPlaying ? 0.2 : 0.08),
              blurRadius: 32,
            ),
          ],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            SizedBox(width: size, height: size, child: child),
            Positioned(
              right: 18,
              bottom: 18,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 280),
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: isPlaying ? secondary : Colors.white38,
                  shape: BoxShape.circle,
                  boxShadow: [
                    if (isPlaying)
                      BoxShadow(
                        color: secondary.withValues(alpha: 0.65),
                        blurRadius: 16,
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LyricsPanel extends StatelessWidget {
  const _LyricsPanel({super.key, required this.lyrics});

  final LyricResult lyrics;

  @override
  Widget build(BuildContext context) {
    final hasTimed = lyrics.timed && lyrics.lines.isNotEmpty;

    return Container(
      width: double.infinity,
      height: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        color: Colors.black.withValues(alpha: 0.24),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: hasTimed
                ? BlocSelector<PlayerBloc, PlayerState, int>(
                    selector: (state) => lyrics.activeIndexAt(state.position),
                    builder: (context, activeIndex) {
                      return _TimedLyricsView(
                        lines: lyrics.lines.cast<LyricLine>(),
                        activeIndex: activeIndex,
                      );
                    },
                  )
                : _PlainLyricsView(lines: lyrics.lines.cast<String>()),
          ),
        ],
      ),
    );
  }
}

class _TimedLyricsView extends StatefulWidget {
  const _TimedLyricsView({required this.lines, required this.activeIndex});

  final List<LyricLine> lines;
  final int activeIndex;

  @override
  State<_TimedLyricsView> createState() => _TimedLyricsViewState();
}

class _TimedLyricsViewState extends State<_TimedLyricsView> {
  final ItemScrollController _controller = ItemScrollController();
  int? _pendingIndex;
  int? _centeredIndex;
  bool _scrolling = false;

  @override
  void initState() {
    super.initState();
    _scheduleScroll(widget.activeIndex);
  }

  @override
  void didUpdateWidget(covariant _TimedLyricsView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.activeIndex != widget.activeIndex) {
      _scheduleScroll(widget.activeIndex);
    }
  }

  void _scheduleScroll(int index) {
    if (index < 0 || index >= widget.lines.length) return;
    _pendingIndex = index;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _drainPendingScroll();
    });
  }

  Future<void> _drainPendingScroll() async {
    if (_scrolling || !mounted) return;
    if (!_controller.isAttached) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _drainPendingScroll();
      });
      return;
    }
    final target = _pendingIndex;
    if (target == null) return;
    _pendingIndex = null;
    _scrolling = true;
    final distance = (target - (_centeredIndex ?? target)).abs();
    final durationMs = (280 + distance * 16).clamp(280, 520);
    try {
      await _controller.scrollTo(
        index: target,
        alignment: 0.42,
        duration: Duration(milliseconds: durationMs),
        curve: Curves.easeOutCubic,
      );
      _centeredIndex = target;
    } finally {
      _scrolling = false;
      if (_pendingIndex != null && mounted) {
        _drainPendingScroll();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final initialIndex = widget.activeIndex.clamp(0, widget.lines.length - 1);
    return ScrollablePositionedList.separated(
      itemScrollController: _controller,
      initialScrollIndex: initialIndex,
      initialAlignment: 0.42,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(vertical: 64),
      itemCount: widget.lines.length,
      separatorBuilder: (context, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final line = widget.lines[index];
        final active = index == widget.activeIndex;
        return RepaintBoundary(
          key: ValueKey(line.timestamp.inMilliseconds),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 12),
            decoration: BoxDecoration(
              color: active
                  ? Colors.white.withValues(alpha: 0.075)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(14),
            ),
            child: InkWell(
              onTap: () =>
                  context.read<PlayerBloc>().add(PlayerSeek(line.timestamp)),
              child: AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                style:
                    (Theme.of(context).textTheme.titleMedium ??
                            const TextStyle())
                        .copyWith(
                          color: active ? Colors.white : Colors.white60,
                          fontWeight: active
                              ? FontWeight.w700
                              : FontWeight.w500,
                          height: 1.28,
                        ),
                child: Text(line.text),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _PlainLyricsView extends StatelessWidget {
  const _PlainLyricsView({required this.lines});

  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    if (lines.isEmpty) {
      return Center(
        child: Text(
          'No se encontraron letras para este tema',
          textAlign: TextAlign.center,
          style: Theme.of(
            context,
          ).textTheme.bodyLarge?.copyWith(color: Colors.white70),
        ),
      );
    }

    return ListView.separated(
      physics: const BouncingScrollPhysics(),
      itemCount: lines.length,
      separatorBuilder: (context, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        return Text(
          lines[index],
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: Colors.white.withValues(alpha: 0.88),
            height: 1.35,
          ),
        );
      },
    );
  }
}

class _CompactTrackInfo extends StatelessWidget {
  const _CompactTrackInfo({required this.title, required this.artist});

  final String title;
  final String artist;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Column(
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(
              context,
            ).textTheme.headlineMedium?.copyWith(height: 1.05, fontSize: 23),
          ),
          const SizedBox(height: 7),
          Text(
            artist,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: Colors.white.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReactiveControlDeck extends StatefulWidget {
  const _ReactiveControlDeck();

  @override
  State<_ReactiveControlDeck> createState() => _ReactiveControlDeckState();
}

class _ReactiveControlDeckState extends State<_ReactiveControlDeck> {
  bool _isDragging = false;
  double _dragProgress = 0;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PlayerBloc, PlayerState>(
      buildWhen: (previous, current) =>
          previous.position != current.position ||
          previous.duration != current.duration ||
          previous.status != current.status ||
          previous.shuffleEnabled != current.shuffleEnabled ||
          previous.repeatMode != current.repeatMode,
      builder: (context, state) {
        final progress = _isDragging ? _dragProgress : state.progress;
        final displayPosition = Duration(
          milliseconds: (state.duration.inMilliseconds * progress).round(),
        );
        return _ControlDeck(
          progress: progress,
          position: displayPosition,
          duration: state.duration,
          isPlaying: state.status == PlayerStatus.playing,
          shuffleEnabled: state.shuffleEnabled,
          repeatMode: state.repeatMode,
          onProgressChanged: (value) {
            setState(() {
              _isDragging = true;
              _dragProgress = value;
            });
          },
          onProgressChangeEnd: (value) {
            final position = Duration(
              milliseconds: (state.duration.inMilliseconds * value).round(),
            );
            context.read<PlayerBloc>().add(PlayerSeek(position));
            setState(() => _isDragging = false);
          },
          onPlayPause: () =>
              context.read<PlayerBloc>().add(const PlayerTogglePlayPause()),
          onPrevious: () =>
              context.read<PlayerBloc>().add(const PlayerSkipPrevious()),
          onNext: () => context.read<PlayerBloc>().add(const PlayerSkipNext()),
          onToggleShuffle: () =>
              context.read<PlayerBloc>().add(const PlayerToggleShuffle()),
          onCycleRepeat: () =>
              context.read<PlayerBloc>().add(const PlayerCycleRepeat()),
        );
      },
    );
  }
}

class _ControlDeck extends StatelessWidget {
  const _ControlDeck({
    required this.progress,
    required this.position,
    required this.duration,
    required this.isPlaying,
    required this.shuffleEnabled,
    required this.repeatMode,
    required this.onProgressChanged,
    required this.onProgressChangeEnd,
    required this.onPlayPause,
    required this.onPrevious,
    required this.onNext,
    required this.onToggleShuffle,
    required this.onCycleRepeat,
  });

  final double progress;
  final Duration position;
  final Duration duration;
  final bool isPlaying;
  final bool shuffleEnabled;
  final PlaybackRepeatMode repeatMode;
  final ValueChanged<double> onProgressChanged;
  final ValueChanged<double> onProgressChangeEnd;
  final VoidCallback onPlayPause;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onToggleShuffle;
  final VoidCallback onCycleRepeat;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: 24,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        children: [
          CustomProgressSlider(
            progress: progress,
            position: position,
            duration: duration,
            onChanged: onProgressChanged,
            onChangeEnd: onProgressChangeEnd,
          ),
          const SizedBox(height: 18),
          PlayerControls(
            isPlaying: isPlaying,
            shuffleEnabled: shuffleEnabled,
            repeatMode: repeatMode,
            onPlayPause: onPlayPause,
            onPrevious: onPrevious,
            onNext: onNext,
            onToggleShuffle: onToggleShuffle,
            onCycleRepeat: onCycleRepeat,
          ),
        ],
      ),
    );
  }
}
