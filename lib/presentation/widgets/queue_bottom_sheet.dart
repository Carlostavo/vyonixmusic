import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vyonixmusic/core/utils/duration_formatter.dart';
import 'package:vyonixmusic/data/models/song.dart';
import 'package:vyonixmusic/data/repositories/library_repository.dart';
import 'package:vyonixmusic/presentation/blocs/player/player_bloc.dart';
import 'package:vyonixmusic/presentation/blocs/player/player_state.dart';
import 'package:vyonixmusic/presentation/blocs/theme/theme_bloc.dart';
import 'package:vyonixmusic/presentation/widgets/album_art_widget.dart';

class QueueBottomSheet extends StatefulWidget {
  const QueueBottomSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => MultiBlocProvider(
        providers: [
          BlocProvider.value(value: context.read<PlayerBloc>()),
          BlocProvider.value(value: context.read<ThemeBloc>()),
        ],
        child: RepositoryProvider.value(
          value: context.read<LibraryRepository>(),
          child: const QueueBottomSheet(),
        ),
      ),
    );
  }

  @override
  State<QueueBottomSheet> createState() => _QueueBottomSheetState();
}

class _QueueBottomSheetState extends State<QueueBottomSheet> {
  final ScrollController _scrollController = ScrollController();
  final Map<int, GlobalKey> _itemKeys = {};
  int? _lastCenteredSongId;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _centerCurrentSong(PlayerState state) {
    final song = state.currentSong;
    if (song == null || _lastCenteredSongId == song.id) return;
    _lastCenteredSongId = song.id;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final key = _itemKeys[song.id];
      final contextForItem = key?.currentContext;
      if (contextForItem == null) return;
      await Scrollable.ensureVisible(
        contextForItem,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
        alignment: 0.28,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ThemeBloc>().state.profile;

    return DraggableScrollableSheet(
      initialChildSize: 0.72,
      minChildSize: 0.42,
      maxChildSize: 0.94,
      expand: false,
      builder: (context, controller) {
        return Container(
          decoration: BoxDecoration(
            color: profile.surface.withValues(alpha: 0.96),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border.all(color: profile.glassBorder),
            boxShadow: [
              BoxShadow(
                color: profile.primary.withValues(alpha: 0.22),
                blurRadius: 32,
                offset: const Offset(0, -12),
              ),
            ],
          ),
          child: BlocBuilder<PlayerBloc, PlayerState>(
            builder: (context, state) {
              _centerCurrentSong(state);
              final currentSongId = state.currentSong?.id;
              final currentQueueIndex = currentSongId == null
                  ? -1
                  : state.queue.indexWhere((item) => item.id == currentSongId);
              final displaySongs = currentQueueIndex >= 0
                  ? state.queue.sublist(currentQueueIndex)
                  : List<Song>.from(state.queue);
              final nextSong =
                  currentQueueIndex >= 0 &&
                      currentQueueIndex + 1 < state.queue.length
                  ? state.queue[currentQueueIndex + 1]
                  : null;
              return Column(
                children: [
                  const SizedBox(height: 10),
                  Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Cola de reproduccion',
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${state.queue.length} canciones en espera',
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Cerrar',
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                  ),
                  if (state.queue.isEmpty)
                    const Expanded(
                      child: Center(child: Text('No hay canciones en cola')),
                    )
                  else
                    Expanded(
                      child: ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
                        itemCount: displaySongs.length,
                        itemBuilder: (context, index) {
                          final song = displaySongs[index];
                          final playbackIndex = state.queue.indexWhere(
                            (item) => item.id == song.id,
                          );
                          final sourceIndex =
                              state.shuffleEnabled &&
                                  state.queueOrder.isNotEmpty &&
                                  playbackIndex >= 0 &&
                                  playbackIndex < state.queueOrder.length
                              ? state.queueOrder[playbackIndex]
                              : playbackIndex;
                          final isCurrent = song.id == currentSongId;
                          final isNext = song.id == nextSong?.id;
                          return _QueueTile(
                            key: _itemKeys.putIfAbsent(
                              song.id,
                              () => GlobalKey(),
                            ),
                            song: song,
                            index: index,
                            selected: isCurrent,
                            isNext: isNext,
                            onTap: () {
                              context.read<PlayerBloc>().add(
                                PlayerPlayQueueIndex(sourceIndex),
                              );
                            },
                          );
                        },
                      ),
                    ),
                ],
              );
            },
          ),
        );
      },
    );
  }
}

class _QueueTile extends StatelessWidget {
  const _QueueTile({
    super.key,
    required this.song,
    required this.index,
    required this.selected,
    required this.isNext,
    required this.onTap,
  });

  final Song song;
  final int index;
  final bool selected;
  final bool isNext;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ThemeBloc>().state.profile;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      margin: const EdgeInsets.symmetric(vertical: 5),
      decoration: BoxDecoration(
        color: selected
            ? profile.primary.withValues(alpha: 0.18)
            : isNext
            ? profile.secondary.withValues(alpha: 0.14)
            : Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: selected
              ? profile.secondary.withValues(alpha: 0.75)
              : isNext
              ? profile.secondary.withValues(alpha: 0.35)
              : Colors.white10,
        ),
      ),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        leading: Stack(
          clipBehavior: Clip.none,
          children: [
            _QueueArtwork(song: song, selected: selected),
            if (selected || isNext)
              Positioned(
                right: -2,
                bottom: -2,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? profile.secondary
                        : profile.primary.withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: [
                      BoxShadow(
                        color: (selected ? profile.secondary : profile.primary)
                            .withValues(alpha: 0.35),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                  child: Text(
                    selected ? 'Ahora' : 'Sig.',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
          ],
        ),
        title: Text(
          song.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: selected ? Colors.white : null,
            fontWeight: selected || isNext ? FontWeight.w700 : null,
          ),
        ),
        subtitle: Text(
          selected
              ? 'Ahora sonando'
              : isNext
              ? 'Siguiente en cola'
              : song.artist,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Icon(
              selected
                  ? Icons.equalizer_rounded
                  : isNext
                  ? Icons.skip_next_rounded
                  : Icons.drag_indicator_rounded,
              color: selected ? profile.secondary : Colors.white30,
              size: 20,
            ),
            const SizedBox(height: 4),
            Text(
              DurationFormatter.format(song.duration),
              style: Theme.of(context).textTheme.labelMedium,
            ),
          ],
        ),
      ),
    );
  }
}

class _QueueArtwork extends StatefulWidget {
  const _QueueArtwork({required this.song, required this.selected});

  final Song song;
  final bool selected;

  @override
  State<_QueueArtwork> createState() => _QueueArtworkState();
}

class _QueueArtworkState extends State<_QueueArtwork> {
  Uint8List? _artwork;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant _QueueArtwork oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.song.id != widget.song.id) {
      _artwork = null;
      _load();
    }
  }

  Future<void> _load() async {
    if (widget.song.isOnline) return;
    final bytes = await context.read<LibraryRepository>().getArtwork(
      widget.song.id,
    );
    if (mounted) setState(() => _artwork = bytes);
  }

  @override
  Widget build(BuildContext context) {
    return AlbumArtWidget(
      songId: widget.song.id,
      artwork: _artwork,
      artworkUri: widget.song.artworkUri,
      size: 48,
      borderRadius: 14,
      animate: widget.selected,
    );
  }
}
