import 'package:equatable/equatable.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:path/path.dart' as p;

class Song extends Equatable {
  const Song({
    required this.id,
    required this.title,
    required this.artist,
    required this.album,
    required this.duration,
    required this.data,
    this.uri,
    this.artworkUri,
    this.albumId,
    this.artistId,
    this.track,
  });

  final int id;
  final String title;
  final String artist;
  final String album;
  final Duration duration;
  final String data;
  final String? uri;
  final String? artworkUri;
  final int? albumId;
  final int? artistId;
  final int? track;

  factory Song.fromAudioQuery(SongModel model) {
    final rawTitle = model.title.trim();
    final fallbackTitle = model.data.isNotEmpty
        ? p.basenameWithoutExtension(model.data)
        : 'Cancion sin titulo';
    final uri = model.getMap['uri'] as String?;
    return Song(
      id: model.id,
      title: rawTitle.isNotEmpty ? rawTitle : fallbackTitle,
      artist: (model.artist ?? '').trim().isNotEmpty
          ? model.artist!.trim()
          : 'Artista desconocido',
      album: (model.album ?? '').trim().isNotEmpty
          ? model.album!.trim()
          : 'Album desconocido',
      duration: Duration(milliseconds: model.duration ?? 0),
      data: model.data,
      uri: uri,
      albumId: model.albumId,
      artistId: model.artistId,
      track: model.track,
    );
  }

  String get searchKey =>
      '${title.toLowerCase()} ${artist.toLowerCase()} ${album.toLowerCase()} ${p.basenameWithoutExtension(data).toLowerCase()}';

  bool get isOnline {
    final source = uri?.isNotEmpty == true ? uri! : data;
    final parsed = Uri.tryParse(source);
    return parsed != null &&
        (parsed.scheme == 'https' || parsed.scheme == 'http');
  }

  @override
  List<Object?> get props => [
    id,
    title,
    artist,
    album,
    duration,
    data,
    uri,
    artworkUri,
    albumId,
    artistId,
    track,
  ];
}
