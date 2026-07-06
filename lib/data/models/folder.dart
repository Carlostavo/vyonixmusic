import 'package:equatable/equatable.dart';
import 'package:vyonixmusic/data/models/song.dart';

class MusicFolder extends Equatable {
  const MusicFolder({
    required this.path,
    required this.name,
    required this.songCount,
  });

  final String path;
  final String name;
  final int songCount;

  @override
  List<Object?> get props => [path, name, songCount];
}

class FolderGroup {
  FolderGroup({
    required this.folder,
    required this.songs,
  });

  final MusicFolder folder;
  final List<Song> songs;
}
