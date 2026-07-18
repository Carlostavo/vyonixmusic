import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:newpipeextractor_dart/newpipeextractor_dart.dart';
import 'package:vyonixmusic/data/models/song.dart';

class NewPipeService {
  bool get isAvailable => !kIsWeb && Platform.isAndroid;

  static bool isYouTubeUrl(String value) {
    final uri = Uri.tryParse(value.trim());
    if (uri == null || uri.host.isEmpty) return false;
    final host = uri.host.toLowerCase();
    return host == 'youtu.be' ||
        host == 'youtube.com' ||
        host.endsWith('.youtube.com') ||
        host == 'music.youtube.com';
  }

  Future<List<Song>> searchMusic(String query) async {
    _ensureAvailable();
    final normalized = query.trim();
    if (normalized.isEmpty) return const [];

    final page = await SearchExtractor.searchYoutubeMusic(normalized, const []);
    return page.result.videos
        .map(_itemToSong)
        .whereType<Song>()
        .toList(growable: false);
  }

  Future<ResolvedYouTubeStream> resolveAudioStream(String youtubeUrl) async {
    _ensureAvailable();
    final url = youtubeUrl.trim();
    if (!isYouTubeUrl(url)) {
      throw NewPipeException('El enlace no es un video de YouTube valido.');
    }

    final video = await VideoExtractor.getStream(url);
    final audio = video.audioWithHighestQuality;
    final streamUrl = audio?.url?.trim();
    if (streamUrl == null || streamUrl.isEmpty) {
      throw const NewPipeException(
        'No se encontro un stream de audio para este video.',
      );
    }

    final info = video.videoInfo;
    final durationSeconds = info.length ?? 0;
    return ResolvedYouTubeStream(
      streamUrl: streamUrl,
      title: info.name?.trim().isNotEmpty == true
          ? info.name!.trim()
          : 'YouTube',
      artist: info.uploaderName?.trim().isNotEmpty == true
          ? info.uploaderName!.trim()
          : 'YouTube',
      duration: Duration(seconds: durationSeconds.clamp(0, 86400)),
      artworkUrl: _bestThumbnail(info.thumbnails),
    );
  }

  Song songFromSearchItem(StreamInfoItem item) {
    final song = _itemToSong(item);
    if (song == null) {
      throw const NewPipeException('Resultado de busqueda invalido.');
    }
    return song;
  }

  Song? _itemToSong(StreamInfoItem item) {
    final url = item.url?.trim();
    if (url == null || url.isEmpty || !isYouTubeUrl(url)) return null;

    return Song(
      id: _stableOnlineId(url),
      title: item.name?.trim().isNotEmpty == true
          ? item.name!.trim()
          : 'Sin titulo',
      artist: item.uploaderName?.trim().isNotEmpty == true
          ? item.uploaderName!.trim()
          : 'YouTube',
      album: 'YouTube',
      duration: Duration(seconds: (item.duration ?? 0).clamp(0, 86400)),
      data: url,
      uri: url,
      artworkUri: _bestThumbnail(item.thumbnails),
    );
  }

  String? _bestThumbnail(List<String> thumbnails) {
    if (thumbnails.isEmpty) return null;
    for (final url in thumbnails.reversed) {
      final value = url.trim();
      if (value.isNotEmpty) return value;
    }
    return null;
  }

  void _ensureAvailable() {
    if (!isAvailable) {
      throw const NewPipeException(
        'NewPipe solo esta disponible en Android.',
      );
    }
  }

  static int _stableOnlineId(String value) {
    var hash = 0x811c9dc5;
    for (final unit in value.codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & 0x7fffffff;
    }
    return -(hash == 0 ? 1 : hash);
  }
}

class ResolvedYouTubeStream {
  const ResolvedYouTubeStream({
    required this.streamUrl,
    required this.title,
    required this.artist,
    required this.duration,
    this.artworkUrl,
  });

  final String streamUrl;
  final String title;
  final String artist;
  final Duration duration;
  final String? artworkUrl;
}

class NewPipeException implements Exception {
  const NewPipeException(this.message);

  final String message;

  @override
  String toString() => message;
}
