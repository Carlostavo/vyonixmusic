import 'package:equatable/equatable.dart';
import 'package:vyonixmusic/data/models/song.dart';

enum OnlineMusicStatus { initial, loading, loaded, error }

enum RemoteSearchStatus { idle, loading, loaded, error }

class OnlineMusicState extends Equatable {
  const OnlineMusicState({
    this.status = OnlineMusicStatus.initial,
    this.tracks = const [],
    this.query = '',
    this.errorMessage,
    this.searchResults = const [],
    this.remoteSearchStatus = RemoteSearchStatus.idle,
    this.remoteSearchError,
    this.newPipeAvailable = false,
  });

  final OnlineMusicStatus status;
  final List<Song> tracks;
  final String query;
  final String? errorMessage;
  final List<Song> searchResults;
  final RemoteSearchStatus remoteSearchStatus;
  final String? remoteSearchError;
  final bool newPipeAvailable;

  bool get isSearching => query.trim().isNotEmpty;
  bool get isBusy => status == OnlineMusicStatus.loading;
  bool get isRemoteSearching => remoteSearchStatus == RemoteSearchStatus.loading;
  bool get hasRemoteResults => searchResults.isNotEmpty;

  List<Song> get visibleTracks {
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) return tracks;
    return tracks
        .where((song) => song.searchKey.contains(normalized))
        .toList(growable: false);
  }

  OnlineMusicState copyWith({
    OnlineMusicStatus? status,
    List<Song>? tracks,
    String? query,
    String? errorMessage,
    List<Song>? searchResults,
    RemoteSearchStatus? remoteSearchStatus,
    String? remoteSearchError,
    bool? newPipeAvailable,
    bool clearError = false,
    bool clearRemoteSearch = false,
  }) {
    return OnlineMusicState(
      status: status ?? this.status,
      tracks: tracks ?? this.tracks,
      query: query ?? this.query,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
      searchResults: clearRemoteSearch
          ? const []
          : searchResults ?? this.searchResults,
      remoteSearchStatus: clearRemoteSearch
          ? RemoteSearchStatus.idle
          : remoteSearchStatus ?? this.remoteSearchStatus,
      remoteSearchError: clearRemoteSearch
          ? null
          : remoteSearchError ?? this.remoteSearchError,
      newPipeAvailable: newPipeAvailable ?? this.newPipeAvailable,
    );
  }

  @override
  List<Object?> get props => [
    status,
    tracks,
    query,
    errorMessage,
    searchResults,
    remoteSearchStatus,
    remoteSearchError,
    newPipeAvailable,
  ];
}
