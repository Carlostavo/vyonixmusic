import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:vyonixmusic/core/theme/app_colors.dart';
import 'package:vyonixmusic/data/repositories/video_history_repository.dart';
import 'package:vyonixmusic/data/services/audio_handler.dart';
import 'package:vyonixmusic/presentation/blocs/video_library/video_library_cubit.dart';
import 'package:vyonixmusic/presentation/blocs/video_library/video_library_state.dart';
import 'package:vyonixmusic/presentation/screens/video_player/video_player_screen.dart';

class VideoLibraryView extends StatefulWidget {
  const VideoLibraryView({super.key});

  @override
  State<VideoLibraryView> createState() => _VideoLibraryViewState();
}

class _VideoLibraryViewState extends State<VideoLibraryView> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_loadMoreIfNeeded);
    context.read<VideoLibraryCubit>().loadInitial();
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_loadMoreIfNeeded)
      ..dispose();
    super.dispose();
  }

  void _loadMoreIfNeeded() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.extentAfter < 700) {
      context.read<VideoLibraryCubit>().loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<VideoLibraryCubit, VideoLibraryState>(
      builder: (context, state) {
        return switch (state.status) {
          VideoLibraryStatus.initial ||
          VideoLibraryStatus.loading => const Center(
            child: CircularProgressIndicator(color: AppColors.neonCyan),
          ),
          VideoLibraryStatus.permissionDenied => _VideoMessage(
            icon: Icons.video_library_outlined,
            title: 'Acceso a videos requerido',
            message:
                'Permite el acceso para mostrar los videos guardados en el dispositivo.',
            actionLabel: 'Abrir ajustes',
            onAction: context.read<VideoLibraryCubit>().openSettings,
          ),
          VideoLibraryStatus.unsupported => const _VideoMessage(
            icon: Icons.devices_other_rounded,
            title: 'Plataforma en preparacion',
            message:
                'La biblioteca de video local esta disponible en Android, iPhone, iPad y macOS.',
          ),
          VideoLibraryStatus.error => _VideoMessage(
            icon: Icons.error_outline_rounded,
            title: 'No se pudieron cargar los videos',
            message: state.errorMessage ?? 'Intenta nuevamente.',
            actionLabel: 'Reintentar',
            onAction: context.read<VideoLibraryCubit>().refresh,
          ),
          VideoLibraryStatus.loaded => _buildLoaded(context, state),
        };
      },
    );
  }

  Widget _buildLoaded(BuildContext context, VideoLibraryState state) {
    if (state.assets.isEmpty) {
      return const _VideoMessage(
        icon: Icons.video_collection_outlined,
        title: 'No hay videos locales',
        message: 'Los videos del dispositivo apareceran aqui.',
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = switch (constraints.maxWidth) {
          >= 1000 => 5,
          >= 720 => 4,
          >= 520 => 3,
          _ => 2,
        };
        return RawScrollbar(
          controller: _scrollController,
          thumbVisibility: state.visibleAssets.length > columns * 3,
          interactive: true,
          thickness: 6,
          radius: const Radius.circular(99),
          child: CustomScrollView(
            controller: _scrollController,
            physics: const ClampingScrollPhysics(),
            scrollCacheExtent: const ScrollCacheExtent.pixels(800),
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 4, 12, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${state.totalCount} videos',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Actualizar videos',
                        onPressed: context.read<VideoLibraryCubit>().refresh,
                        icon: const Icon(Icons.refresh_rounded),
                      ),
                    ],
                  ),
                ),
              ),
              if (state.visibleAssets.isEmpty)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(child: Text('No se encontraron videos')),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 100),
                  sliver: SliverGrid.builder(
                    itemCount: state.visibleAssets.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.93,
                    ),
                    itemBuilder: (context, index) {
                      final asset = state.visibleAssets[index];
                      return RepaintBoundary(
                        child: _VideoTile(
                          key: ValueKey(asset.id),
                          asset: asset,
                          onTap: () =>
                              _openVideo(context, asset, state.visibleAssets),
                        ),
                      );
                    },
                  ),
                ),
              if (state.loadingMore)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.only(bottom: 112),
                    child: Center(
                      child: CircularProgressIndicator(
                        color: AppColors.neonCyan,
                        strokeWidth: 2,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _openVideo(
    BuildContext context,
    AssetEntity asset,
    List<AssetEntity> queue,
  ) async {
    await context.read<VyonixAudioHandler>().pause();
    if (!context.mounted) return;
    final history = context.read<VideoHistoryRepository>();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => VideoPlayerScreen(
          initialAsset: asset,
          queue: List<AssetEntity>.unmodifiable(queue),
          historyRepository: history,
        ),
      ),
    );
  }
}

class _VideoTile extends StatefulWidget {
  const _VideoTile({super.key, required this.asset, required this.onTap});

  final AssetEntity asset;
  final VoidCallback onTap;

  @override
  State<_VideoTile> createState() => _VideoTileState();
}

class _VideoTileState extends State<_VideoTile> {
  late final Future<Uint8List?> _thumbnail;

  @override
  void initState() {
    super.initState();
    _thumbnail = widget.asset.thumbnailDataWithSize(
      const ThumbnailSize(480, 270),
      quality: 72,
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: Colors.white.withValues(alpha: 0.075),
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: widget.onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  FutureBuilder<Uint8List?>(
                    future: _thumbnail,
                    builder: (context, snapshot) {
                      final bytes = snapshot.data;
                      if (bytes == null) {
                        return DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                scheme.primary.withValues(alpha: 0.68),
                                scheme.tertiary.withValues(alpha: 0.46),
                              ],
                            ),
                          ),
                          child: const Icon(
                            Icons.movie_rounded,
                            color: Colors.white70,
                            size: 38,
                          ),
                        );
                      }
                      return Image.memory(
                        bytes,
                        fit: BoxFit.cover,
                        gaplessPlayback: true,
                        filterQuality: FilterQuality.low,
                      );
                    },
                  ),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Color(0xB3000000)],
                      ),
                    ),
                  ),
                  const Center(
                    child: Icon(
                      Icons.play_circle_fill_rounded,
                      size: 42,
                      color: Colors.white,
                    ),
                  ),
                  Positioned(
                    right: 8,
                    bottom: 7,
                    child: _VideoBadge(
                      label: _formatDuration(widget.asset.videoDuration),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 9, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.asset.title ?? 'Video sin nombre',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${widget.asset.width} x ${widget.asset.height}',
                    maxLines: 1,
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VideoBadge extends StatelessWidget {
  const _VideoBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _VideoMessage extends StatelessWidget {
  const _VideoMessage({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 48,
              color: Theme.of(context).colorScheme.secondary,
            ),
            const SizedBox(height: 18),
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 9),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: onAction,
                icon: const Icon(Icons.settings_rounded),
                label: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

String _formatDuration(Duration value) {
  final hours = value.inHours;
  final minutes = value.inMinutes.remainder(60).toString().padLeft(2, '0');
  final seconds = value.inSeconds.remainder(60).toString().padLeft(2, '0');
  return hours > 0 ? '$hours:$minutes:$seconds' : '$minutes:$seconds';
}
