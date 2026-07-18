// ignore_for_file: prefer_initializing_formals

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vyonixmusic/data/repositories/favorites_repository.dart';
import 'package:vyonixmusic/data/repositories/library_repository.dart';
import 'package:vyonixmusic/data/repositories/recent_repository.dart';
import 'package:vyonixmusic/presentation/blocs/library/library_state.dart';

class LibraryBloc extends Bloc<LibraryEvent, LibraryState> {
  LibraryBloc({
    required LibraryRepository libraryRepository,
    required RecentRepository recentRepository,
    required FavoritesRepository favoritesRepository,
  }) : _libraryRepository = libraryRepository,
       _recentRepository = recentRepository,
       _favoritesRepository = favoritesRepository,
       super(const LibraryState()) {
    on<LibraryStarted>(_onStarted);
    on<LibrarySearchChanged>(_onSearchChanged);
    on<LibraryTabChanged>(_onTabChanged);
    on<LibraryRefreshRequested>(_onRefresh);
    on<LibraryFavoriteToggled>(_onFavoriteToggled);
  }

  final LibraryRepository _libraryRepository;
  final RecentRepository _recentRepository;
  final FavoritesRepository _favoritesRepository;

  Future<void> _onStarted(
    LibraryStarted event,
    Emitter<LibraryState> emit,
  ) async {
    emit(state.copyWith(status: LibraryStatus.loading, errorMessage: null));
    try {
      final songs = await _libraryRepository.loadSongs();
      if (songs.isEmpty) {
        final granted = await _libraryRepository.ensurePermissions();
        if (!granted) {
          emit(state.copyWith(status: LibraryStatus.permissionDenied));
          return;
        }
      }

      final recent = await _recentRepository.getRecentSongs(songs);
      final favoriteIds = await _favoritesRepository.getFavoriteIds();
      final favorites = songs
          .where((song) => favoriteIds.contains(song.id))
          .toList();
      emit(
        state.copyWith(
          status: LibraryStatus.loaded,
          allSongs: songs,
          filteredSongs: songs,
          recentSongs: recent,
          favoriteSongs: favorites,
          albums: _libraryRepository.groupAlbums(songs),
          artists: _libraryRepository.groupArtists(songs),
          folders: _libraryRepository.groupFolders(songs),
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(status: LibraryStatus.error, errorMessage: e.toString()),
      );
    }
  }

  void _onSearchChanged(
    LibrarySearchChanged event,
    Emitter<LibraryState> emit,
  ) {
    final filtered = _libraryRepository.filterSongs(
      state.allSongs,
      event.query,
    );
    emit(
      state.copyWith(
        searchQuery: event.query,
        filteredSongs: filtered,
        albums: _libraryRepository.groupAlbums(filtered),
        artists: _libraryRepository.groupArtists(filtered),
        folders: _libraryRepository.groupFolders(filtered),
      ),
    );
  }

  void _onTabChanged(LibraryTabChanged event, Emitter<LibraryState> emit) {
    emit(state.copyWith(activeTab: event.tab));
  }

  Future<void> _onRefresh(
    LibraryRefreshRequested event,
    Emitter<LibraryState> emit,
  ) async {
    emit(state.copyWith(status: LibraryStatus.loading));
    try {
      final songs = await _libraryRepository.loadSongs(forceRefresh: true);
      final recent = await _recentRepository.getRecentSongs(songs);
      final favoriteIds = await _favoritesRepository.getFavoriteIds();
      final favorites = songs
          .where((song) => favoriteIds.contains(song.id))
          .toList();
      final filtered = _libraryRepository.filterSongs(songs, state.searchQuery);
      emit(
        state.copyWith(
          status: LibraryStatus.loaded,
          allSongs: songs,
          filteredSongs: filtered,
          recentSongs: recent,
          favoriteSongs: favorites,
          albums: _libraryRepository.groupAlbums(filtered),
          artists: _libraryRepository.groupArtists(filtered),
          folders: _libraryRepository.groupFolders(filtered),
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(status: LibraryStatus.error, errorMessage: e.toString()),
      );
    }
  }

  Future<void> _onFavoriteToggled(
    LibraryFavoriteToggled event,
    Emitter<LibraryState> emit,
  ) async {
    await _favoritesRepository.toggleFavorite(event.song.id);
    final favoriteIds = await _favoritesRepository.getFavoriteIds();
    emit(
      state.copyWith(
        favoriteSongs: state.allSongs
            .where((s) => favoriteIds.contains(s.id))
            .toList(),
      ),
    );
  }
}
