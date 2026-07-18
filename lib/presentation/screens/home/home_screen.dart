import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vyonixmusic/core/theme/app_colors.dart';
import 'package:vyonixmusic/presentation/blocs/library/library_bloc.dart';
import 'package:vyonixmusic/presentation/blocs/library/library_state.dart';
import 'package:vyonixmusic/presentation/blocs/online_music/online_music_cubit.dart';
import 'package:vyonixmusic/presentation/blocs/online_music/online_music_state.dart';
import 'package:vyonixmusic/presentation/blocs/player/player_bloc.dart';
import 'package:vyonixmusic/presentation/blocs/player/player_state.dart';
import 'package:vyonixmusic/presentation/blocs/theme/theme_bloc.dart';
import 'package:vyonixmusic/presentation/blocs/video_library/video_library_cubit.dart';
import 'package:vyonixmusic/presentation/screens/online_music/online_music_view.dart';
import 'package:vyonixmusic/presentation/screens/video_library/video_library_view.dart';
import 'package:vyonixmusic/presentation/screens/theme_settings/theme_settings_screen.dart';
import 'package:vyonixmusic/presentation/widgets/library_tab_bar.dart';
import 'package:vyonixmusic/presentation/widgets/mini_player_bar.dart';
import 'package:vyonixmusic/presentation/widgets/album_art_widget.dart';
import 'package:vyonixmusic/presentation/widgets/song_list_tile.dart';
import 'package:vyonixmusic/presentation/widgets/glass_search_bar.dart';
import 'package:vyonixmusic/presentation/widgets/glass_container.dart';
import 'package:vyonixmusic/data/repositories/library_repository.dart';
import 'package:vyonixmusic/data/models/album.dart';
import 'package:vyonixmusic/data/models/artist.dart';
import 'package:vyonixmusic/data/models/folder.dart';
import 'package:vyonixmusic/data/models/song.dart';
import 'dart:typed_data';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    context.read<LibraryBloc>().add(const LibraryStarted());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeProfile = context.watch<ThemeBloc>().state.profile;

    return Scaffold(
      extendBody: true,
      body: Container(
        decoration: BoxDecoration(gradient: themeProfile.backgroundGradient),
        child: SafeArea(
          child: BlocListener<PlayerBloc, PlayerState>(
            listenWhen: (prev, curr) =>
                prev.status != curr.status && curr.status == PlayerStatus.error,
            listener: (context, state) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    state.errorMessage ?? 'No se pudo reproducir la cancion.',
                  ),
                ),
              );
            },
            child: BlocBuilder<LibraryBloc, LibraryState>(
              builder: (context, state) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Vyonix',
                                  style: Theme.of(context)
                                      .textTheme
                                      .displayLarge
                                      ?.copyWith(
                                        foreground: Paint()
                                          ..shader = themeProfile.accentGradient
                                              .createShader(
                                                const Rect.fromLTWH(
                                                  0,
                                                  0,
                                                  180,
                                                  40,
                                                ),
                                              ),
                                      ),
                                ),
                              ),
                              IconButton(
                                tooltip: 'Temas',
                                icon: const Icon(Icons.palette_rounded),
                                color: Theme.of(context).colorScheme.secondary,
                                onPressed: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) =>
                                          const ThemeSettingsScreen(),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Tu biblioteca local y tus fuentes',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 16),
                          GlassSearchBar(
                            controller: _searchController,
                            hintText: _searchHint(state.activeTab),
                            onChanged: (query) {
                              if (state.activeTab == LibraryTab.videos) {
                                context.read<VideoLibraryCubit>().search(query);
                              } else if (state.activeTab == LibraryTab.online) {
                                context.read<OnlineMusicCubit>().search(query);
                              } else {
                                context.read<LibraryBloc>().add(
                                  LibrarySearchChanged(query),
                                );
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                    LibraryTabBar(
                      activeTab: state.activeTab,
                      onTabChanged: (tab) {
                        context.read<LibraryBloc>().add(LibraryTabChanged(tab));
                        if (tab == LibraryTab.videos) {
                          context.read<VideoLibraryCubit>().loadInitial();
                        } else if (tab == LibraryTab.online) {
                          final online = context.read<OnlineMusicCubit>();
                          if (online.state.status ==
                              OnlineMusicStatus.initial) {
                            online.loadInitial(query: _searchController.text);
                          } else {
                            online.search(_searchController.text);
                          }
                        }
                      },
                    ),
                    const SizedBox(height: 8),
                    Expanded(child: _buildBody(state)),
                  ],
                );
              },
            ),
          ),
        ),
      ),
      bottomNavigationBar: const Column(
        mainAxisSize: MainAxisSize.min,
        children: [MiniPlayerBar()],
      ),
    );
  }

  Widget _buildBody(LibraryState state) {
    if (state.activeTab == LibraryTab.videos) {
      return const VideoLibraryView();
    }
    if (state.activeTab == LibraryTab.online) {
      return const OnlineMusicView();
    }
    return switch (state.status) {
      LibraryStatus.initial || LibraryStatus.loading => const Center(
        child: CircularProgressIndicator(color: AppColors.neonCyan),
      ),
      LibraryStatus.permissionDenied => _MessageView(
        title: 'Permisos requeridos',
        message:
            'Concede acceso a tu biblioteca musical para escanear canciones locales.',
        actionLabel: 'Reintentar',
        onAction: () =>
            context.read<LibraryBloc>().add(const LibraryRefreshRequested()),
      ),
      LibraryStatus.error => _MessageView(
        title: 'Error al cargar',
        message: state.errorMessage ?? 'Ocurrió un error inesperado.',
        actionLabel: 'Reintentar',
        onAction: () =>
            context.read<LibraryBloc>().add(const LibraryRefreshRequested()),
      ),
      LibraryStatus.loaded => RefreshIndicator(
        notificationPredicate: (_) => false,
        color: AppColors.neonCyan,
        onRefresh: () async {
          context.read<LibraryBloc>().add(const LibraryRefreshRequested());
          await context.read<LibraryBloc>().stream.firstWhere(
            (s) => s.status != LibraryStatus.loading,
          );
        },
        child: _buildLibraryContent(state),
      ),
    };
  }

  Widget _buildLibraryContent(LibraryState state) {
    return switch (state.activeTab) {
      LibraryTab.songs => _SongsTab(
        songs: state.filteredSongs,
        favoriteIds: state.favoriteSongs.map((song) => song.id).toSet(),
        onSongTap: _playSong,
      ),
      LibraryTab.favorites => _SongsTab(
        songs: state.favoriteSongs,
        favoriteIds: state.favoriteSongs.map((song) => song.id).toSet(),
        emptyText: 'No has agregado canciones a tu playlist',
        onSongTap: _playSong,
      ),
      LibraryTab.online => const OnlineMusicView(),
      LibraryTab.videos => const VideoLibraryView(),
      LibraryTab.albums => _AlbumsTab(
        albums: state.albums,
        onAlbumTap: (songs) => _playSong(songs.first, queue: songs),
      ),
      LibraryTab.artists => _ArtistsTab(
        artists: state.artists,
        onArtistTap: (songs) => _playSong(songs.first, queue: songs),
      ),
      LibraryTab.folders => _FoldersTab(
        folders: state.folders,
        onFolderTap: (songs) => _playSong(songs.first, queue: songs),
      ),
    };
  }

  void _playSong(Song song, {List<Song>? queue}) {
    final libraryState = context.read<LibraryBloc>().state;
    context.read<PlayerBloc>().add(
      PlayerPlaySong(song, queue: queue ?? libraryState.allSongs),
    );
  }

  String _searchHint(LibraryTab tab) => switch (tab) {
    LibraryTab.online => 'Buscar musica en YouTube...',
    LibraryTab.videos => 'Buscar videos...',
    _ => 'Buscar canciones, albumes, artistas...',
  };
}

class _SongsTab extends StatefulWidget {
  const _SongsTab({
    required this.songs,
    required this.favoriteIds,
    required this.onSongTap,
    this.emptyText = 'No se encontraron canciones',
  });

  final List<Song> songs;
  final Set<int> favoriteIds;
  final ValueChanged<Song> onSongTap;
  final String emptyText;

  @override
  State<_SongsTab> createState() => _SongsTabState();
}

class _SongsTabState extends State<_SongsTab> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.songs.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(height: 120),
          Center(child: Text(widget.emptyText)),
        ],
      );
    }

    return RawScrollbar(
      controller: _scrollController,
      thumbVisibility: widget.songs.length > 10,
      interactive: true,
      thickness: 7,
      radius: const Radius.circular(99),
      mainAxisMargin: 10,
      crossAxisMargin: 4,
      child: CustomScrollView(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(
          parent: ClampingScrollPhysics(),
        ),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.only(bottom: 100),
            sliver: SliverFixedExtentList.builder(
              itemCount: widget.songs.length,
              itemExtent: 88,
              itemBuilder: (context, index) {
                final song = widget.songs[index];
                final isFavorite = widget.favoriteIds.contains(song.id);
                return RepaintBoundary(
                  child: SongListTile(
                    key: ValueKey(song.id),
                    song: song,
                    isFavorite: isFavorite,
                    onTap: () => widget.onSongTap(song),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _AlbumsTab extends StatelessWidget {
  const _AlbumsTab({required this.albums, required this.onAlbumTap});

  final List<AlbumGroup> albums;
  final ValueChanged<List<Song>> onAlbumTap;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
      itemCount: albums.length,
      itemBuilder: (context, index) {
        final group = albums[index];
        return ListTile(
          contentPadding: const EdgeInsets.symmetric(vertical: 8),
          leading: CircleAvatar(
            backgroundColor: AppColors.neonPurple.withValues(alpha: 0.3),
            child: const Icon(Icons.album_rounded),
          ),
          title: Text(group.album.name),
          subtitle: Text(
            '${group.album.artist} · ${group.album.songCount} canciones',
          ),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => onAlbumTap(group.songs),
        );
      },
    );
  }
}

class _ArtistsTab extends StatelessWidget {
  const _ArtistsTab({required this.artists, required this.onArtistTap});

  final List<ArtistGroup> artists;
  final ValueChanged<List<Song>> onArtistTap;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
      itemCount: artists.length,
      itemBuilder: (context, index) {
        final group = artists[index];
        return ListTile(
          contentPadding: const EdgeInsets.symmetric(vertical: 8),
          leading: CircleAvatar(
            backgroundColor: AppColors.neonCyan.withValues(alpha: 0.25),
            child: const Icon(Icons.person_rounded),
          ),
          title: Text(group.artist.name),
          subtitle: Text('${group.artist.songCount} canciones'),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => onArtistTap(group.songs),
        );
      },
    );
  }
}

enum _FolderViewMode { list, grid }

class _FoldersTab extends StatefulWidget {
  const _FoldersTab({required this.folders, required this.onFolderTap});

  final List<FolderGroup> folders;
  final ValueChanged<List<Song>> onFolderTap;

  @override
  State<_FoldersTab> createState() => _FoldersTabState();
}

class _FoldersTabState extends State<_FoldersTab> {
  _FolderViewMode _viewMode = _FolderViewMode.list;

  @override
  Widget build(BuildContext context) {
    if (widget.folders.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          SizedBox(height: 120),
          Center(child: Text('No se encontraron carpetas')),
        ],
      );
    }

    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${widget.folders.length} carpetas',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                _FolderModeButton(
                  icon: Icons.view_list_rounded,
                  selected: _viewMode == _FolderViewMode.list,
                  onTap: () => setState(() => _viewMode = _FolderViewMode.list),
                ),
                const SizedBox(width: 8),
                _FolderModeButton(
                  icon: Icons.grid_view_rounded,
                  selected: _viewMode == _FolderViewMode.grid,
                  onTap: () => setState(() => _viewMode = _FolderViewMode.grid),
                ),
              ],
            ),
          ),
        ),
        if (_viewMode == _FolderViewMode.list)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
            sliver: SliverList.builder(
              itemCount: widget.folders.length,
              itemBuilder: (context, index) {
                final group = widget.folders[index];
                return _FolderListTile(
                  group: group,
                  onTap: () => widget.onFolderTap(group.songs),
                );
              },
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
            sliver: SliverGrid.builder(
              itemCount: widget.folders.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.92,
              ),
              itemBuilder: (context, index) {
                final group = widget.folders[index];
                return _FolderGridTile(
                  group: group,
                  onTap: () => widget.onFolderTap(group.songs),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _FolderModeButton extends StatelessWidget {
  const _FolderModeButton({
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Material(
      color: selected
          ? scheme.primary.withValues(alpha: 0.32)
          : Colors.white.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: 42,
          height: 38,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected
                  ? scheme.secondary.withValues(alpha: 0.58)
                  : Colors.white24,
            ),
          ),
          child: Icon(icon, color: selected ? Colors.white : Colors.white60),
        ),
      ),
    );
  }
}

class _FolderListTile extends StatelessWidget {
  const _FolderListTile({required this.group, required this.onTap});

  final FolderGroup group;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return GlassContainer(
      borderRadius: 18,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      onTap: onTap,
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: scheme.tertiary.withValues(alpha: 0.22),
            child: Icon(Icons.folder_rounded, color: scheme.tertiary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  group.folder.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  '${group.folder.songCount} canciones',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: Colors.white54),
        ],
      ),
    );
  }
}

class _FolderGridTile extends StatelessWidget {
  const _FolderGridTile({required this.group, required this.onTap});

  final FolderGroup group;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final coverSong = group.songs.first;

    return GlassContainer(
      borderRadius: 22,
      padding: const EdgeInsets.all(12),
      onTap: onTap,
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          scheme.tertiary.withValues(alpha: 0.18),
          scheme.surface.withValues(alpha: 0.72),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 1.55,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _FolderCover(song: coverSong),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.45),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 12,
                    bottom: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '${group.folder.songCount} canciones',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            group.folder.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _FolderCover extends StatefulWidget {
  const _FolderCover({required this.song});

  final Song song;

  @override
  State<_FolderCover> createState() => _FolderCoverState();
}

class _FolderCoverState extends State<_FolderCover> {
  Uint8List? _artwork;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final bytes = await context.read<LibraryRepository>().getArtwork(
      widget.song.id,
    );
    if (mounted) setState(() => _artwork = bytes);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest.shortestSide;
        return AlbumArtWidget(
          songId: widget.song.id,
          artwork: _artwork,
          artworkUri: widget.song.artworkUri,
          size: size,
          borderRadius: 18,
          elevated: false,
        );
      },
    );
  }
}

class _MessageView extends StatelessWidget {
  const _MessageView({
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 20),
            FilledButton(onPressed: onAction, child: Text(actionLabel)),
          ],
        ),
      ),
    );
  }
}
