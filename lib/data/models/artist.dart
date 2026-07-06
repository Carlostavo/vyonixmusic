import 'package:equatable/equatable.dart';
import 'package:vyonixmusic/data/models/song.dart';

class Artist extends Equatable {
  const Artist({
    required this.id,
    required this.name,
    required this.songCount,
    this.artworkId,
  });

  final int id;
  final String name;
  final int songCount;
  final int? artworkId;

  @override
  List<Object?> get props => [id, name, songCount, artworkId];
}

class ArtistGroup {
  ArtistGroup({
    required this.artist,
    required this.songs,
  });

  final Artist artist;
  final List<Song> songs;
}
