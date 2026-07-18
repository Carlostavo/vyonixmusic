import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vyonixmusic/data/models/song.dart';
import 'package:vyonixmusic/data/repositories/online_music_repository.dart';
import 'package:vyonixmusic/data/services/newpipe_service.dart';
import 'package:vyonixmusic/presentation/blocs/online_music/online_music_state.dart';

class OnlineMusicCubit extends Cubit<OnlineMusicState> {
  OnlineMusicCubit(this._repository) : super(const OnlineMusicState());

  final OnlineMusicRepository _repository;
  Timer? _searchDebounce;

  Future<void> loadInitial({String query = '', bool force = false}) async {
    if (!force && state.status != OnlineMusicStatus.initial) {
      search(query);
      return;
    }
    await _load(query.trim());
  }

  void search(String query) {
    _searchDebounce?.cancel();
    emit(
      state.copyWith(
        query: query,
        clearError: true,
        clearRemoteSearch: query.trim().isEmpty,
      ),
    );

    final normalized = query.trim();
    if (normalized.isEmpty || !state.newPipeAvailable) return;

    _searchDebounce = Timer(const Duration(milliseconds: 450), () {
      unawaited(_searchRemote(normalized));
    });
  }

  Future<void> retry() => _load(state.query);

  Future<void> refresh() => _load(state.query);

  Future<Song> addTrack({
    required String url,
    required String title,
    String artist = '',
    String artworkUrl = '',
  }) async {
    emit(state.copyWith(status: OnlineMusicStatus.loading, clearError: true));
    try {
      final song = await _repository.addTrack(
        url: url,
        title: title,
        artist: artist,
        artworkUrl: artworkUrl,
      );
      await _emitLibrary();
      return song;
    } catch (error) {
      _emitError(error);
      rethrow;
    }
  }

  Future<Song> saveYouTubeTrack(Song song) async {
    emit(state.copyWith(status: OnlineMusicStatus.loading, clearError: true));
    try {
      final saved = await _repository.addYouTubeTrack(song);
      await _emitLibrary();
      return saved;
    } catch (error) {
      _emitError(error);
      rethrow;
    }
  }

  Future<int> importPlaylist(String url) async {
    emit(state.copyWith(status: OnlineMusicStatus.loading, clearError: true));
    try {
      final count = await _repository.importPlaylist(url);
      await _emitLibrary();
      return count;
    } catch (error) {
      _emitError(error);
      rethrow;
    }
  }

  Future<void> removeTrack(int songId) async {
    emit(state.copyWith(status: OnlineMusicStatus.loading, clearError: true));
    try {
      await _repository.removeTrack(songId);
      await _emitLibrary();
    } catch (error) {
      _emitError(error);
      rethrow;
    }
  }

  Future<void> _load(String query) async {
    emit(
      state.copyWith(
        status: OnlineMusicStatus.loading,
        query: query,
        clearError: true,
        newPipeAvailable: _repository.newPipeAvailable,
      ),
    );
    try {
      await _emitLibrary();
      if (query.isNotEmpty && _repository.newPipeAvailable) {
        await _searchRemote(query);
      }
    } catch (error) {
      _emitError(error);
    }
  }

  Future<void> _searchRemote(String query) async {
    if (!_repository.newPipeAvailable) return;

    emit(
      state.copyWith(
        remoteSearchStatus: RemoteSearchStatus.loading,
        clearRemoteSearch: true,
      ),
    );

    try {
      final results = await _repository.searchYouTubeMusic(query);
      if (isClosed || state.query.trim() != query) return;
      emit(
        state.copyWith(
          searchResults: results,
          remoteSearchStatus: RemoteSearchStatus.loaded,
          clearRemoteSearch: false,
        ),
      );
    } catch (error) {
      if (isClosed || state.query.trim() != query) return;
      final message = error is NewPipeException || error is OnlineMusicException
          ? error.toString()
          : 'No se pudo buscar en YouTube.';
      emit(
        state.copyWith(
          remoteSearchStatus: RemoteSearchStatus.error,
          remoteSearchError: message,
          clearRemoteSearch: false,
        ),
      );
    }
  }

  Future<void> _emitLibrary() async {
    final tracks = await _repository.loadLibrary();
    if (isClosed) return;
    emit(
      state.copyWith(
        status: OnlineMusicStatus.loaded,
        tracks: tracks,
        newPipeAvailable: _repository.newPipeAvailable,
        clearError: true,
      ),
    );
  }

  void _emitError(Object error) {
    if (isClosed) return;
    emit(
      state.copyWith(
        status: OnlineMusicStatus.error,
        errorMessage: error.toString(),
      ),
    );
  }

  @override
  Future<void> close() {
    _searchDebounce?.cancel();
    return super.close();
  }
}
