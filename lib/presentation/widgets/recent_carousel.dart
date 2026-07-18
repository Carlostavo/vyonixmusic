import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vyonixmusic/data/models/song.dart';
import 'package:vyonixmusic/data/repositories/library_repository.dart';
import 'package:vyonixmusic/presentation/blocs/theme/theme_bloc.dart';
import 'package:vyonixmusic/presentation/widgets/album_art_widget.dart';
import 'package:vyonixmusic/presentation/widgets/glass_container.dart';

class RecentCarousel extends StatelessWidget {
  const RecentCarousel({
    super.key,
    required this.songs,
    required this.onSongTap,
  });

  final List<Song> songs;
  final ValueChanged<Song> onSongTap;

  @override
  Widget build(BuildContext context) {
    if (songs.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: Text(
            'Escuchadas recientemente',
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        SizedBox(
          height: 168,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: songs.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final song = songs[index];
              return _RecentCard(song: song, onTap: () => onSongTap(song));
            },
          ),
        ),
      ],
    );
  }
}

class _RecentCard extends StatefulWidget {
  const _RecentCard({required this.song, required this.onTap});

  final Song song;
  final VoidCallback onTap;

  @override
  State<_RecentCard> createState() => _RecentCardState();
}

class _RecentCardState extends State<_RecentCard> {
  Uint8List? _artwork;

  @override
  void initState() {
    super.initState();
    _loadArtwork();
  }

  Future<void> _loadArtwork() async {
    if (widget.song.isOnline) return;
    final repo = context.read<LibraryRepository>();
    final bytes = await repo.getArtwork(widget.song.id);
    if (mounted) setState(() => _artwork = bytes);
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ThemeBloc>().state.profile;

    return SizedBox(
      width: 140,
      child: GlassContainer(
        borderRadius: 20,
        onTap: widget.onTap,
        padding: const EdgeInsets.all(12),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            profile.primary.withValues(alpha: 0.18),
            profile.secondary.withValues(alpha: 0.08),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AlbumArtWidget(
              songId: widget.song.id,
              artwork: _artwork,
              artworkUri: widget.song.artworkUri,
              size: 116,
              borderRadius: 16,
            ),
            const SizedBox(height: 10),
            Text(
              widget.song.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontSize: 14),
            ),
            Text(
              widget.song.artist,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}
