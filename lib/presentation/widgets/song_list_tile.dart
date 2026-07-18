import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vyonixmusic/core/theme/app_colors.dart';
import 'package:vyonixmusic/core/utils/duration_formatter.dart';
import 'package:vyonixmusic/data/models/song.dart';
import 'package:vyonixmusic/data/repositories/library_repository.dart';
import 'package:vyonixmusic/presentation/blocs/library/library_bloc.dart';
import 'package:vyonixmusic/presentation/blocs/library/library_state.dart';
import 'package:vyonixmusic/presentation/widgets/album_art_widget.dart';
import 'package:vyonixmusic/presentation/widgets/glass_container.dart';

class SongListTile extends StatelessWidget {
  const SongListTile({
    super.key,
    required this.song,
    required this.onTap,
    this.isFavorite = false,
    this.onMenuTap,
  });

  final Song song;
  final VoidCallback onTap;
  final bool isFavorite;
  final VoidCallback? onMenuTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: GlassContainer(
        borderRadius: 16,
        onTap: onTap,
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            _ArtworkLoader(key: ValueKey(song.id), song: song),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    song.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    song.artist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            Text(
              DurationFormatter.format(song.duration),
              style: Theme.of(context).textTheme.labelMedium,
            ),
            IconButton(
              icon: const Icon(Icons.more_horiz_rounded),
              color: AppColors.textSecondary,
              onPressed: onMenuTap ?? () => _showMenu(context),
            ),
          ],
        ),
      ),
    );
  }

  void _showMenu(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.backgroundSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(
                isFavorite
                    ? Icons.remove_circle_outline_rounded
                    : Icons.favorite_rounded,
              ),
              title: Text(
                isFavorite ? 'Quitar de playlist' : 'Agregar a playlist',
              ),
              onTap: () {
                Navigator.pop(context);
                context.read<LibraryBloc>().add(LibraryFavoriteToggled(song));
              },
            ),
            ListTile(
              leading: const Icon(Icons.play_arrow_rounded),
              title: const Text('Reproducir'),
              onTap: () {
                Navigator.pop(context);
                onTap();
              },
            ),
            ListTile(
              leading: const Icon(Icons.album_rounded),
              title: Text('Álbum: ${song.album}'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ArtworkLoader extends StatefulWidget {
  const _ArtworkLoader({super.key, required this.song});

  final Song song;

  @override
  State<_ArtworkLoader> createState() => _ArtworkLoaderState();
}

class _ArtworkLoaderState extends State<_ArtworkLoader> {
  Uint8List? _artwork;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (widget.song.isOnline) return;
    final repo = context.read<LibraryRepository>();
    final bytes = await repo.getArtwork(widget.song.id);
    if (mounted) setState(() => _artwork = bytes);
  }

  @override
  Widget build(BuildContext context) {
    return AlbumArtWidget(
      songId: widget.song.id,
      artwork: _artwork,
      artworkUri: widget.song.artworkUri,
      size: 52,
      borderRadius: 14,
    );
  }
}
