import 'package:equatable/equatable.dart';
import 'package:vyonixmusic/data/models/album.dart';
import 'package:vyonixmusic/data/models/artist.dart';
import 'package:vyonixmusic/data/models/folder.dart';
import 'package:vyonixmusic/data/models/song.dart';

enum LibraryTab { songs, favorites, online, videos, albums, artists, folders }

enum LibraryStatus { initial, loading, loaded, permissionDenied, error }

class LibraryState extends Equatable {
  const LibraryState({
    this.status = LibraryStatus.initial,
    this.allSongs = const [],
    this.filteredSongs = const [],
    this.recentSongs = const [],
    this.favoriteSongs = const [],
    this.albums = const [],
    this.artists = const [],
    this.folders = const [],
    this.searchQuery = '',
    this.activeTab = LibraryTab.songs,
    this.errorMessage,
  });

  final LibraryStatus status;
  final List<Song> allSongs;
  final List<Song> filteredSongs;
  final List<Song> recentSongs;
  final List<Song> favoriteSongs;
  final List<AlbumGroup> albums;
  final List<ArtistGroup> artists;
  final List<FolderGroup> folders;
  final String searchQuery;
  final LibraryTab activeTab;
  final String? errorMessage;

  LibraryState copyWith({
    LibraryStatus? status,
    List<Song>? allSongs,
    List<Song>? filteredSongs,
    List<Song>? recentSongs,
    List<Song>? favoriteSongs,
    List<AlbumGroup>? albums,
    List<ArtistGroup>? artists,
    List<FolderGroup>? folders,
    String? searchQuery,
    LibraryTab? activeTab,
    String? errorMessage,
  }) {
    return LibraryState(
      status: status ?? this.status,
      allSongs: allSongs ?? this.allSongs,
      filteredSongs: filteredSongs ?? this.filteredSongs,
      recentSongs: recentSongs ?? this.recentSongs,
      favoriteSongs: favoriteSongs ?? this.favoriteSongs,
      albums: albums ?? this.albums,
      artists: artists ?? this.artists,
      folders: folders ?? this.folders,
      searchQuery: searchQuery ?? this.searchQuery,
      activeTab: activeTab ?? this.activeTab,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [
    status,
    allSongs,
    filteredSongs,
    recentSongs,
    favoriteSongs,
    albums,
    artists,
    folders,
    searchQuery,
    activeTab,
    errorMessage,
  ];
}

abstract class LibraryEvent extends Equatable {
  const LibraryEvent();

  @override
  List<Object?> get props => [];
}

class LibraryStarted extends LibraryEvent {
  const LibraryStarted();
}

class LibrarySearchChanged extends LibraryEvent {
  const LibrarySearchChanged(this.query);

  final String query;

  @override
  List<Object?> get props => [query];
}

class LibraryTabChanged extends LibraryEvent {
  const LibraryTabChanged(this.tab);

  final LibraryTab tab;

  @override
  List<Object?> get props => [tab];
}

class LibraryRefreshRequested extends LibraryEvent {
  const LibraryRefreshRequested();
}

class LibrarySongPlayed extends LibraryEvent {
  const LibrarySongPlayed(this.song);

  final Song song;

  @override
  List<Object?> get props => [song];
}

class LibraryFavoriteToggled extends LibraryEvent {
  const LibraryFavoriteToggled(this.song);

  final Song song;

  @override
  List<Object?> get props => [song];
}
