import 'package:equatable/equatable.dart';
import 'package:vyonixmusic/data/models/song.dart';

class Album extends Equatable {
  const Album({
    required this.id,
    required this.name,
    required this.artist,
    required this.songCount,
    this.artworkId,
  });

  final int id;
  final String name;
  final String artist;
  final int songCount;
  final int? artworkId;

  @override
  List<Object?> get props => [id, name, artist, songCount, artworkId];
}

class AlbumGroup {
  AlbumGroup({
    required this.album,
    required this.songs,
  });

  final Album album;
  final List<Song> songs;
}
