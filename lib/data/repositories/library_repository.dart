import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:on_audio_query/on_audio_query.dart';
import 'package:path/path.dart' as p;
import 'package:vyonixmusic/core/utils/permission_helper.dart';
import 'package:vyonixmusic/data/models/album.dart';
import 'package:vyonixmusic/data/models/artist.dart';
import 'package:vyonixmusic/data/models/folder.dart';
import 'package:vyonixmusic/data/models/song.dart';

class LibraryRepository {
  LibraryRepository({OnAudioQuery? audioQuery})
      : _audioQuery = audioQuery ?? OnAudioQuery();

  final OnAudioQuery _audioQuery;
  List<Song>? _cachedSongs;

  OnAudioQuery get audioQuery => _audioQuery;

  Future<bool> ensurePermissions() async {
    if (kIsWeb) return false;
    await PermissionHelper.requestMediaPermissions();
    return PermissionHelper.checkAndRequest(_audioQuery);
  }

  Future<List<Song>> loadSongs({bool forceRefresh = false}) async {
    if (_cachedSongs != null && !forceRefresh) {
      return _cachedSongs!;
    }

    final granted = await ensurePermissions();
    if (!granted) return [];

    try {
      final rawSongs = await _audioQuery.querySongs(
        sortType: SongSortType.TITLE,
        orderType: OrderType.ASC_OR_SMALLER,
        uriType: UriType.EXTERNAL,
        ignoreCase: true,
      );

      _cachedSongs = rawSongs.map(Song.fromAudioQuery).toList();
      return _cachedSongs!;
    } catch (_) {
      _cachedSongs = [];
      return const [];
    }
  }

  List<Song> filterSongs(List<Song> songs, String query) {
    if (query.trim().isEmpty) return songs;
    final normalized = query.trim().toLowerCase();
    return songs
        .where((song) => song.searchKey.contains(normalized))
        .toList(growable: false);
  }

  List<AlbumGroup> groupAlbums(List<Song> songs) {
    final map = <int, List<Song>>{};
    for (final song in songs) {
      final albumId = song.albumId ?? song.id;
      map.putIfAbsent(albumId, () => []).add(song);
    }

    return map.entries.map((entry) {
      final albumSongs = entry.value;
      final first = albumSongs.first;
      return AlbumGroup(
        album: Album(
          id: entry.key,
          name: first.album,
          artist: first.artist,
          songCount: albumSongs.length,
          artworkId: first.id,
        ),
        songs: albumSongs,
      );
    }).toList()
      ..sort((a, b) => a.album.name.compareTo(b.album.name));
  }

  List<ArtistGroup> groupArtists(List<Song> songs) {
    final map = <String, List<Song>>{};
    for (final song in songs) {
      map.putIfAbsent(song.artist, () => []).add(song);
    }

    return map.entries.map((entry) {
      final artistSongs = entry.value;
      return ArtistGroup(
        artist: Artist(
          id: artistSongs.first.artistId ?? artistSongs.first.id,
          name: entry.key,
          songCount: artistSongs.length,
          artworkId: artistSongs.first.id,
        ),
        songs: artistSongs,
      );
    }).toList()
      ..sort((a, b) => a.artist.name.compareTo(b.artist.name));
  }

  List<FolderGroup> groupFolders(List<Song> songs) {
    final map = <String, List<Song>>{};
    for (final song in songs) {
      final folderPath = p.dirname(song.data);
      map.putIfAbsent(folderPath, () => []).add(song);
    }

    return map.entries.map((entry) {
      return FolderGroup(
        folder: MusicFolder(
          path: entry.key,
          name: p.basename(entry.key),
          songCount: entry.value.length,
        ),
        songs: entry.value,
      );
    }).toList()
      ..sort((a, b) => a.folder.name.compareTo(b.folder.name));
  }

  Future<Uint8List?> getArtwork(int songId) async {
    if (kIsWeb) return null;
    try {
      return _audioQuery.queryArtwork(
        songId,
        ArtworkType.AUDIO,
        size: 512,
      );
    } catch (_) {
      return null;
    }
  }
}
