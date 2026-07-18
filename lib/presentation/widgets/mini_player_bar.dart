import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vyonixmusic/core/theme/app_colors.dart';
import 'package:vyonixmusic/data/models/song.dart';
import 'package:vyonixmusic/data/repositories/library_repository.dart';
import 'package:vyonixmusic/presentation/blocs/player/player_bloc.dart';
import 'package:vyonixmusic/presentation/blocs/player/player_state.dart';
import 'package:vyonixmusic/presentation/blocs/theme/theme_bloc.dart';
import 'package:vyonixmusic/presentation/screens/now_playing/now_playing_screen.dart';
import 'package:vyonixmusic/presentation/widgets/album_art_widget.dart';
import 'package:vyonixmusic/presentation/widgets/glass_container.dart';
import 'package:vyonixmusic/presentation/widgets/queue_bottom_sheet.dart';

class MiniPlayerBar extends StatefulWidget {
  const MiniPlayerBar({super.key});

  @override
  State<MiniPlayerBar> createState() => _MiniPlayerBarState();
}

class _MiniPlayerBarState extends State<MiniPlayerBar> {
  Uint8List? _artwork;
  double _dragDy = 0;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<PlayerBloc, PlayerState>(
      listenWhen: (prev, curr) => prev.currentSong?.id != curr.currentSong?.id,
      listener: (context, state) {
        if (state.currentSong != null) {
          _loadArtwork(state.currentSong!);
        }
      },
      builder: (context, state) {
        if (!state.hasTrack) return const SizedBox.shrink();

        final song = state.currentSong!;
        final isPlaying = state.status == PlayerStatus.playing;
        final profile = context.watch<ThemeBloc>().state.profile;

        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onVerticalDragUpdate: (details) {
              if (details.delta.dy < 0) {
                setState(() {
                  _dragDy = (_dragDy + details.delta.dy).clamp(-120.0, 0.0);
                });
              }
            },
            onVerticalDragEnd: (details) {
              final shouldOpen =
                  _dragDy < -36 || (details.primaryVelocity ?? 0) < -650;
              _dragDy = 0;
              if (shouldOpen) {
                Navigator.of(context).push(
                  PageRouteBuilder(
                    opaque: false,
                    barrierColor: Colors.black.withValues(alpha: 0.18),
                    pageBuilder: (_, _, _) => const NowPlayingScreen(),
                    transitionsBuilder: (_, animation, _, child) {
                      return FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position:
                              Tween<Offset>(
                                begin: const Offset(0, 0.18),
                                end: Offset.zero,
                              ).animate(
                                CurvedAnimation(
                                  parent: animation,
                                  curve: Curves.easeOutCubic,
                                ),
                              ),
                          child: child,
                        ),
                      );
                    },
                  ),
                );
              }
              if (mounted) setState(() {});
            },
            child: Transform.translate(
              offset: Offset(0, _dragDy),
              child: GlassContainer(
                borderRadius: 20,
                onTap: () {
                  Navigator.of(context).push(
                    PageRouteBuilder(
                      opaque: false,
                      barrierColor: Colors.black.withValues(alpha: 0.18),
                      pageBuilder: (_, _, _) => const NowPlayingScreen(),
                      transitionsBuilder: (_, animation, _, child) {
                        return FadeTransition(
                          opacity: animation,
                          child: SlideTransition(
                            position:
                                Tween<Offset>(
                                  begin: const Offset(0, 0.18),
                                  end: Offset.zero,
                                ).animate(
                                  CurvedAnimation(
                                    parent: animation,
                                    curve: Curves.easeOutCubic,
                                  ),
                                ),
                            child: child,
                          ),
                        );
                      },
                    ),
                  );
                },
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                gradient: LinearGradient(
                  colors: [
                    profile.primary.withValues(alpha: 0.22),
                    profile.surface.withValues(alpha: 0.8),
                  ],
                ),
                child: Row(
                  children: [
                    AlbumArtWidget(
                      songId: song.id,
                      artwork: _artwork,
                      artworkUri: song.artworkUri,
                      size: 48,
                      borderRadius: 12,
                      animate: isPlaying,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            song.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            song.artist,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Cola',
                      icon: const Icon(Icons.queue_music_rounded),
                      color: AppColors.textSecondary,
                      onPressed: () => QueueBottomSheet.show(context),
                    ),
                    IconButton(
                      tooltip: isPlaying ? 'Pausar' : 'Reproducir',
                      icon: Icon(
                        isPlaying
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                      ),
                      color: profile.secondary,
                      onPressed: () => context.read<PlayerBloc>().add(
                        const PlayerTogglePlayPause(),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.skip_previous_rounded),
                      color: AppColors.textSecondary,
                      onPressed: () => context.read<PlayerBloc>().add(
                        const PlayerSkipPrevious(),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.skip_next_rounded),
                      color: AppColors.textSecondary,
                      onPressed: () => context.read<PlayerBloc>().add(
                        const PlayerSkipNext(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _loadArtwork(Song song) async {
    if (song.isOnline) {
      if (mounted) setState(() => _artwork = null);
      return;
    }
    final bytes = await context.read<LibraryRepository>().getArtwork(song.id);
    if (mounted &&
        context.read<PlayerBloc>().state.currentSong?.id == song.id) {
      setState(() => _artwork = bytes);
    }
  }
}
