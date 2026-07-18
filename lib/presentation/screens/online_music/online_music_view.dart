import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vyonixmusic/core/theme/app_colors.dart';
import 'package:vyonixmusic/core/utils/duration_formatter.dart';
import 'package:vyonixmusic/data/models/song.dart';
import 'package:vyonixmusic/data/services/newpipe_service.dart';
import 'package:vyonixmusic/presentation/blocs/online_music/online_music_cubit.dart';
import 'package:vyonixmusic/presentation/blocs/online_music/online_music_state.dart';
import 'package:vyonixmusic/presentation/blocs/player/player_bloc.dart';
import 'package:vyonixmusic/presentation/blocs/player/player_state.dart';
import 'package:vyonixmusic/presentation/widgets/glass_container.dart';

class OnlineMusicView extends StatefulWidget {
  const OnlineMusicView({super.key});

  @override
  State<OnlineMusicView> createState() => _OnlineMusicViewState();
}

class _OnlineMusicViewState extends State<OnlineMusicView> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    context.read<OnlineMusicCubit>().loadInitial();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<OnlineMusicCubit, OnlineMusicState>(
      builder: (context, state) {
        if (state.status == OnlineMusicStatus.initial ||
            (state.isBusy && state.tracks.isEmpty && !state.isSearching)) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.neonCyan),
          );
        }

        final visibleTracks = state.visibleTracks;
        final showRemoteSection = state.isSearching && state.newPipeAvailable;
        final showSavedSection = !state.isSearching || visibleTracks.isNotEmpty;
        final isEmpty =
            !showRemoteSection &&
            visibleTracks.isEmpty &&
            !state.isRemoteSearching;

        return RawScrollbar(
          controller: _scrollController,
          thumbVisibility: true,
          interactive: true,
          thickness: 6,
          radius: const Radius.circular(99),
          child: CustomScrollView(
            controller: _scrollController,
            physics: const ClampingScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: _SourcesHeader(
                  state: state,
                  onAdd: _showAddSource,
                  onImport: _showImportPlaylist,
                ),
              ),
              if (state.isBusy)
                const SliverToBoxAdapter(
                  child: LinearProgressIndicator(
                    minHeight: 2,
                    color: AppColors.neonCyan,
                    backgroundColor: Colors.transparent,
                  ),
                ),
              if (showRemoteSection) ...[
                SliverToBoxAdapter(child: _RemoteSearchHeader(state: state)),
                if (state.isRemoteSearching)
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: AppColors.neonCyan,
                        ),
                      ),
                    ),
                  )
                else if (state.remoteSearchStatus == RemoteSearchStatus.error)
                  SliverToBoxAdapter(
                    child: _RemoteSearchError(
                      message: state.remoteSearchError ?? 'Error de busqueda',
                    ),
                  )
                else if (state.searchResults.isEmpty)
                  const SliverToBoxAdapter(
                    child: _RemoteSearchEmpty(),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(12, 2, 12, 8),
                    sliver: SliverFixedExtentList.builder(
                      itemCount: state.searchResults.length,
                      itemExtent: 88,
                      itemBuilder: (context, index) {
                        final song = state.searchResults[index];
                        return RepaintBoundary(
                          child: _YouTubeResultTile(
                            key: ValueKey('yt-${song.id}'),
                            song: song,
                            onTap: () => _play(song, state.searchResults),
                            onSave: () => _saveYouTubeTrack(song),
                          ),
                        );
                      },
                    ),
                  ),
              ],
              if (showSavedSection && state.isSearching && visibleTracks.isNotEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 8, 18, 4),
                    child: Text(
                      'Mis fuentes guardadas',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: Colors.white70,
                      ),
                    ),
                  ),
                ),
              if (isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _SourcesEmpty(
                    isSearching: state.isSearching,
                    newPipeAvailable: state.newPipeAvailable,
                    errorMessage: state.errorMessage,
                    onAdd: _showAddSource,
                    onImport: _showImportPlaylist,
                  ),
                )
              else if (visibleTracks.isNotEmpty)
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    12,
                    state.isSearching ? 2 : 2,
                    12,
                    104,
                  ),
                  sliver: SliverFixedExtentList.builder(
                    itemCount: visibleTracks.length,
                    itemExtent: 88,
                    itemBuilder: (context, index) {
                      final song = visibleTracks[index];
                      return RepaintBoundary(
                        child: _SourceTrackTile(
                          key: ValueKey(song.id),
                          song: song,
                          onTap: () => _play(song, visibleTracks),
                          onRemove: () => _remove(song),
                        ),
                      );
                    },
                  ),
                )
              else
                const SliverToBoxAdapter(child: SizedBox(height: 104)),
            ],
          ),
        );
      },
    );
  }

  void _play(Song song, List<Song> queue) {
    context.read<PlayerBloc>().add(PlayerPlaySong(song, queue: queue));
  }

  Future<void> _saveYouTubeTrack(Song song) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await context.read<OnlineMusicCubit>().saveYouTubeTrack(song);
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text('"${song.title}" guardada en Mis fuentes.')),
      );
    } catch (error) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _showAddSource() async {
    final draft = await showModalBottomSheet<_TrackDraft>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _SourceFormSheet(),
    );
    if (!mounted || draft == null) return;

    final messenger = ScaffoldMessenger.of(context);
    try {
      await context.read<OnlineMusicCubit>().addTrack(
        url: draft.url,
        title: draft.title,
        artist: draft.artist,
        artworkUrl: draft.artworkUrl,
      );
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(content: Text('Fuente agregada a tu biblioteca.')),
      );
    } catch (error) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _showImportPlaylist() async {
    final url = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _PlaylistFormSheet(),
    );
    if (!mounted || url == null) return;

    final messenger = ScaffoldMessenger.of(context);
    try {
      final count = await context.read<OnlineMusicCubit>().importPlaylist(url);
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text('$count fuentes importadas.')),
      );
    } catch (error) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _remove(Song song) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Quitar fuente'),
        content: Text('Se quitara "${song.title}" de Mis fuentes.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Quitar'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;

    final messenger = ScaffoldMessenger.of(context);
    try {
      await context.read<OnlineMusicCubit>().removeTrack(song.id);
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(content: Text('Fuente eliminada.')),
      );
    } catch (error) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }
}

class _SourcesHeader extends StatelessWidget {
  const _SourcesHeader({
    required this.state,
    required this.onAdd,
    required this.onImport,
  });

  final OnlineMusicState state;
  final VoidCallback onAdd;
  final VoidCallback onImport;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final title = state.isSearching ? 'YouTube Music' : 'Mis fuentes';
    final subtitle = state.isSearching
        ? 'Busqueda con NewPipe'
        : '${state.tracks.length} streams guardados';

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 6, 10, 12),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: scheme.secondary.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: scheme.secondary.withValues(alpha: 0.4),
              ),
            ),
            child: Icon(
              state.isSearching
                  ? Icons.play_circle_outline_rounded
                  : Icons.cloud_queue_rounded,
              color: scheme.secondary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  subtitle,
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: Colors.white60),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Importar M3U',
            onPressed: state.isBusy ? null : onImport,
            icon: const Icon(Icons.playlist_add_rounded),
          ),
          IconButton(
            tooltip: 'Agregar enlace',
            onPressed: state.isBusy ? null : onAdd,
            color: scheme.secondary,
            icon: const Icon(Icons.add_link_rounded),
          ),
        ],
      ),
    );
  }
}

class _RemoteSearchHeader extends StatelessWidget {
  const _RemoteSearchHeader({required this.state});

  final OnlineMusicState state;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
      child: Row(
        children: [
          const Icon(Icons.search_rounded, size: 18, color: AppColors.neonCyan),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Resultados para "${state.query.trim()}"',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.white70,
              ),
            ),
          ),
          if (state.hasRemoteResults)
            Text(
              '${state.searchResults.length}',
              style: Theme.of(context).textTheme.labelSmall,
            ),
        ],
      ),
    );
  }
}

class _RemoteSearchError extends StatelessWidget {
  const _RemoteSearchError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 12, 28, 20),
      child: Column(
        children: [
          const Icon(Icons.error_outline_rounded, color: Colors.orangeAccent),
          const SizedBox(height: 8),
          Text(message, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

class _RemoteSearchEmpty extends StatelessWidget {
  const _RemoteSearchEmpty();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 24, 28, 20),
      child: Column(
        children: [
          const Icon(Icons.search_off_rounded, size: 40, color: Colors.white54),
          const SizedBox(height: 10),
          Text(
            'Sin resultados en YouTube',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ],
      ),
    );
  }
}

class _YouTubeResultTile extends StatelessWidget {
  const _YouTubeResultTile({
    super.key,
    required this.song,
    required this.onTap,
    required this.onSave,
  });

  final Song song;
  final VoidCallback onTap;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: GlassContainer(
        borderRadius: 16,
        onTap: onTap,
        padding: const EdgeInsets.fromLTRB(10, 9, 2, 9),
        child: Row(
          children: [
            _OnlineArtwork(uri: song.artworkUri, isYouTube: true),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    song.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    song.artist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Text(
              song.duration > Duration.zero
                  ? DurationFormatter.format(song.duration)
                  : 'YT',
              style: Theme.of(context).textTheme.labelSmall,
            ),
            PopupMenuButton<_TrackAction>(
              tooltip: 'Opciones',
              icon: Icon(Icons.more_vert_rounded, color: scheme.secondary),
              onSelected: (action) {
                if (action == _TrackAction.play) onTap();
                if (action == _TrackAction.save) onSave();
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: _TrackAction.play,
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.play_arrow_rounded),
                    title: Text('Reproducir'),
                  ),
                ),
                PopupMenuItem(
                  value: _TrackAction.save,
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.bookmark_add_outlined),
                    title: Text('Guardar'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SourceTrackTile extends StatelessWidget {
  const _SourceTrackTile({
    super.key,
    required this.song,
    required this.onTap,
    required this.onRemove,
  });

  final Song song;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isYouTube = NewPipeService.isYouTubeUrl(song.data);
    final host = isYouTube
        ? 'YouTube'
        : (Uri.tryParse(song.data)?.host ?? 'stream');
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: GlassContainer(
        borderRadius: 16,
        onTap: onTap,
        padding: const EdgeInsets.fromLTRB(10, 9, 2, 9),
        child: Row(
          children: [
            _OnlineArtwork(uri: song.artworkUri, isYouTube: isYouTube),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    song.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${song.artist} - $host',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Text(
              song.duration > Duration.zero
                  ? DurationFormatter.format(song.duration)
                  : isYouTube
                  ? 'YT'
                  : 'STREAM',
              style: Theme.of(context).textTheme.labelSmall,
            ),
            PopupMenuButton<_TrackAction>(
              tooltip: 'Opciones de fuente',
              icon: Icon(Icons.more_vert_rounded, color: scheme.secondary),
              onSelected: (action) {
                if (action == _TrackAction.play) onTap();
                if (action == _TrackAction.remove) onRemove();
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: _TrackAction.play,
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.play_arrow_rounded),
                    title: Text('Reproducir'),
                  ),
                ),
                PopupMenuItem(
                  value: _TrackAction.remove,
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.delete_outline_rounded),
                    title: Text('Quitar'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

enum _TrackAction { play, save, remove }

class _OnlineArtwork extends StatelessWidget {
  const _OnlineArtwork({this.uri, this.isYouTube = false});

  final String? uri;
  final bool isYouTube;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fallback = Container(
      color: scheme.primary.withValues(alpha: 0.28),
      alignment: Alignment.center,
      child: Icon(
        isYouTube ? Icons.play_circle_fill_rounded : Icons.graphic_eq_rounded,
        color: scheme.secondary,
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(13),
      child: SizedBox.square(
        dimension: 54,
        child: uri == null
            ? fallback
            : Image.network(
                uri!,
                fit: BoxFit.cover,
                filterQuality: FilterQuality.medium,
                frameBuilder: (context, child, frame, synchronous) =>
                    synchronous || frame != null ? child : fallback,
                errorBuilder: (_, _, _) => fallback,
              ),
      ),
    );
  }
}

class _SourcesEmpty extends StatelessWidget {
  const _SourcesEmpty({
    required this.isSearching,
    required this.newPipeAvailable,
    required this.errorMessage,
    required this.onAdd,
    required this.onImport,
  });

  final bool isSearching;
  final bool newPipeAvailable;
  final String? errorMessage;
  final VoidCallback onAdd;
  final VoidCallback onImport;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(28, 12, 28, 110),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isSearching
                  ? Icons.search_rounded
                  : Icons.cloud_upload_outlined,
              size: 48,
              color: AppColors.neonCyan,
            ),
            const SizedBox(height: 14),
            Text(
              isSearching ? 'Busca musica online' : 'Tu biblioteca online',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              isSearching
                  ? (newPipeAvailable
                        ? 'Escribe en la barra de busqueda para encontrar canciones en YouTube Music con NewPipe.'
                        : 'NewPipe solo esta disponible en Android. Puedes agregar streams directos o listas M3U.')
                  : 'Agrega streams directos, importa listas M3U o busca musica en YouTube.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            if (errorMessage != null) ...[
              const SizedBox(height: 8),
              Text(
                errorMessage!,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
            if (!isSearching) ...[
              const SizedBox(height: 20),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 10,
                runSpacing: 10,
                children: [
                  FilledButton.icon(
                    onPressed: onAdd,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.neonCyan,
                      foregroundColor: const Color(0xFF0B0B12),
                    ),
                    icon: const Icon(Icons.add_link_rounded),
                    label: const Text('Agregar enlace'),
                  ),
                  OutlinedButton.icon(
                    onPressed: onImport,
                    icon: const Icon(Icons.playlist_add_rounded),
                    label: const Text('Importar M3U'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SourceFormSheet extends StatefulWidget {
  const _SourceFormSheet();

  @override
  State<_SourceFormSheet> createState() => _SourceFormSheetState();
}

class _SourceFormSheetState extends State<_SourceFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _urlController = TextEditingController();
  final _titleController = TextEditingController();
  final _artistController = TextEditingController();
  final _artworkController = TextEditingController();

  @override
  void dispose() {
    _urlController.dispose();
    _titleController.dispose();
    _artistController.dispose();
    _artworkController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _FormShell(
      title: 'Agregar fuente',
      icon: Icons.add_link_rounded,
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            TextFormField(
              controller: _urlController,
              autofocus: true,
              autocorrect: false,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'Enlace directo de audio',
                prefixIcon: Icon(Icons.link_rounded),
              ),
              validator: _requiredUrl,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Titulo',
                prefixIcon: Icon(Icons.music_note_rounded),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _artistController,
              decoration: const InputDecoration(
                labelText: 'Artista',
                prefixIcon: Icon(Icons.person_outline_rounded),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _artworkController,
              autocorrect: false,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'Enlace de portada',
                prefixIcon: Icon(Icons.image_outlined),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _submit,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.neonCyan,
                  foregroundColor: const Color(0xFF0B0B12),
                ),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Agregar a Mis fuentes'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      _TrackDraft(
        url: _urlController.text.trim(),
        title: _titleController.text.trim(),
        artist: _artistController.text.trim(),
        artworkUrl: _artworkController.text.trim(),
      ),
    );
  }
}

class _PlaylistFormSheet extends StatefulWidget {
  const _PlaylistFormSheet();

  @override
  State<_PlaylistFormSheet> createState() => _PlaylistFormSheetState();
}

class _PlaylistFormSheetState extends State<_PlaylistFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _urlController = TextEditingController();

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _FormShell(
      title: 'Importar playlist',
      icon: Icons.playlist_add_rounded,
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            TextFormField(
              controller: _urlController,
              autofocus: true,
              autocorrect: false,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'Enlace M3U',
                prefixIcon: Icon(Icons.link_rounded),
              ),
              validator: _requiredUrl,
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _submit,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.neonCyan,
                  foregroundColor: const Color(0xFF0B0B12),
                ),
                icon: const Icon(Icons.download_rounded),
                label: const Text('Importar'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(context, _urlController.text.trim());
  }
}

class _FormShell extends StatelessWidget {
  const _FormShell({
    required this.title,
    required this.icon,
    required this.child,
  });

  final String title;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border.all(color: Colors.white24),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, 10, 20, 20 + bottomInset),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white30,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Icon(icon, color: Theme.of(context).colorScheme.secondary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      title,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Cerrar',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

class _TrackDraft {
  const _TrackDraft({
    required this.url,
    required this.title,
    required this.artist,
    required this.artworkUrl,
  });

  final String url;
  final String title;
  final String artist;
  final String artworkUrl;
}

String? _requiredUrl(String? value) {
  final uri = Uri.tryParse(value?.trim() ?? '');
  if (uri == null ||
      !const {'http', 'https'}.contains(uri.scheme) ||
      uri.host.isEmpty) {
    return 'Introduce un enlace HTTP o HTTPS valido.';
  }
  return null;
}
