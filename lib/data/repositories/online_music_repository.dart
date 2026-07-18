import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vyonixmusic/data/models/song.dart';
import 'package:vyonixmusic/data/services/newpipe_service.dart';

class OnlineMusicRepository {
  OnlineMusicRepository({http.Client? client, NewPipeService? newPipeService})
    : _client = client ?? http.Client(),
      _newPipe = newPipeService ?? NewPipeService();

  static const _storageKey = 'personal_online_sources_v1';
  static const _requestTimeout = Duration(seconds: 20);
  static const _maxPlaylistEntries = 500;

  final http.Client _client;
  final NewPipeService _newPipe;

  bool get newPipeAvailable => _newPipe.isAvailable;

  Future<List<Song>> loadLibrary() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString(_storageKey);
    if (stored == null || stored.isEmpty) return const [];

    try {
      final decoded = jsonDecode(stored);
      if (decoded is! List) return const [];
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(_songFromJson)
          .whereType<Song>()
          .toList(growable: false);
    } catch (_) {
      throw const OnlineMusicException(
        'No se pudo leer la biblioteca de fuentes guardadas.',
      );
    }
  }

  Future<List<Song>> searchYouTubeMusic(String query) async {
    try {
      return await _newPipe.searchMusic(query);
    } on NewPipeException {
      rethrow;
    } catch (error) {
      throw OnlineMusicException('Error al buscar en YouTube: $error');
    }
  }

  Future<Song> addYouTubeTrack(Song song) async {
    if (!NewPipeService.isYouTubeUrl(song.data)) {
      throw const OnlineMusicException(
        'Solo se pueden guardar enlaces de YouTube desde la busqueda.',
      );
    }

    final normalized = Song(
      id: _stableOnlineId(song.data),
      title: song.title.trim().isEmpty ? 'YouTube' : song.title.trim(),
      artist: song.artist.trim().isEmpty ? 'YouTube' : song.artist.trim(),
      album: 'YouTube',
      duration: song.duration.isNegative ? Duration.zero : song.duration,
      data: song.data.trim(),
      uri: song.data.trim(),
      artworkUri: song.artworkUri,
    );

    final songs = (await loadLibrary()).toList(growable: true)
      ..removeWhere(
        (item) => item.data == normalized.data || item.id == normalized.id,
      )
      ..insert(0, normalized);
    await _save(songs);
    return normalized;
  }

  Future<Song> addTrack({
    required String url,
    required String title,
    String artist = '',
    String artworkUrl = '',
    Duration duration = Duration.zero,
  }) async {
    final streamUri = _validateStreamUri(url);
    final artworkUri = artworkUrl.trim().isEmpty
        ? null
        : _validateRemoteUri(artworkUrl, label: 'portada').toString();
    final normalizedTitle = title.trim().isEmpty
        ? _titleFromUri(streamUri)
        : title.trim();
    final song = Song(
      id: _stableOnlineId(streamUri.toString()),
      title: normalizedTitle,
      artist: artist.trim().isEmpty ? 'Fuente personal' : artist.trim(),
      album: 'Mis fuentes',
      duration: duration.isNegative ? Duration.zero : duration,
      data: streamUri.toString(),
      uri: streamUri.toString(),
      artworkUri: artworkUri,
    );

    final songs = (await loadLibrary()).toList(growable: true)
      ..removeWhere((item) => item.data == song.data || item.id == song.id)
      ..insert(0, song);
    await _save(songs);
    return song;
  }

  Future<int> importPlaylist(String playlistUrl) async {
    final playlistUri = _validateRemoteUri(playlistUrl, label: 'lista M3U');
    final response = await _client
        .get(playlistUri, headers: const {'Accept': 'audio/x-mpegurl, */*'})
        .timeout(_requestTimeout);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw OnlineMusicException(
        'La lista respondio con estado ${response.statusCode}.',
      );
    }

    final body = utf8.decode(response.bodyBytes, allowMalformed: true);
    if (_isHlsManifest(body)) {
      await addTrack(
        url: playlistUri.toString(),
        title: _titleFromUri(playlistUri),
      );
      return 1;
    }

    final imported = _parseM3u(body, playlistUri);
    if (imported.isEmpty) {
      throw const OnlineMusicException(
        'La lista no contiene enlaces de audio compatibles.',
      );
    }

    final current = (await loadLibrary()).toList(growable: true);
    final importedUrls = imported.map((song) => song.data).toSet();
    final merged = <Song>[
      ...imported,
      ...current.where((song) => !importedUrls.contains(song.data)),
    ];
    await _save(merged);
    return imported.length;
  }

  Future<void> removeTrack(int songId) async {
    final songs = (await loadLibrary()).toList(growable: true)
      ..removeWhere((song) => song.id == songId);
    await _save(songs);
  }

  List<Song> _parseM3u(String body, Uri playlistUri) {
    final songs = <Song>[];
    String? pendingLabel;
    String? pendingArtwork;
    Duration pendingDuration = Duration.zero;

    for (final rawLine in const LineSplitter().convert(body)) {
      final line = rawLine.trim();
      if (line.isEmpty) continue;
      if (line.startsWith('#EXTINF:')) {
        final metadata = line.substring('#EXTINF:'.length);
        final comma = metadata.indexOf(',');
        final seconds = int.tryParse(
          (comma < 0 ? metadata : metadata.substring(0, comma)).trim(),
        );
        pendingDuration = Duration(seconds: (seconds ?? 0).clamp(0, 86400));
        pendingLabel = comma < 0 ? null : metadata.substring(comma + 1).trim();
        continue;
      }
      if (line.startsWith('#EXTIMG:')) {
        pendingArtwork = line.substring('#EXTIMG:'.length).trim();
        continue;
      }
      if (line.startsWith('#')) continue;

      try {
        final streamUri = _validateStreamUri(
          playlistUri.resolve(line).toString(),
        );
        final details = _splitTrackLabel(pendingLabel, streamUri);
        final artwork = pendingArtwork == null
            ? null
            : _validateRemoteUri(
                playlistUri.resolve(pendingArtwork).toString(),
                label: 'portada',
              ).toString();
        songs.add(
          Song(
            id: _stableOnlineId(streamUri.toString()),
            title: details.title,
            artist: details.artist,
            album: 'Lista M3U',
            duration: pendingDuration,
            data: streamUri.toString(),
            uri: streamUri.toString(),
            artworkUri: artwork,
          ),
        );
      } on OnlineMusicException {
        // Una entrada invalida no impide importar el resto de la lista.
      }

      pendingLabel = null;
      pendingArtwork = null;
      pendingDuration = Duration.zero;
      if (songs.length >= _maxPlaylistEntries) break;
    }

    final unique = <String, Song>{};
    for (final song in songs) {
      unique[song.data] = song;
    }
    return unique.values.toList(growable: false);
  }

  Future<void> _save(List<Song> songs) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      jsonEncode(songs.map(_songToJson).toList(growable: false)),
    );
  }

  static Map<String, Object?> _songToJson(Song song) => {
    'id': song.id,
    'title': song.title,
    'artist': song.artist,
    'album': song.album,
    'durationMs': song.duration.inMilliseconds,
    'url': song.data,
    'artworkUrl': song.artworkUri,
  };

  static Song? _songFromJson(Map<String, dynamic> json) {
    final url = json['url']?.toString().trim() ?? '';
    final uri = Uri.tryParse(url);
    if (url.isEmpty || uri == null || !_isHttp(uri)) return null;
    final title = json['title']?.toString().trim() ?? '';
    final durationMs = switch (json['durationMs']) {
      int value => value,
      num value => value.round(),
      String value => int.tryParse(value) ?? 0,
      _ => 0,
    };
    return Song(
      id: json['id'] is int
          ? json['id'] as int
          : _stableOnlineId(uri.toString()),
      title: title.isEmpty ? _titleFromUri(uri) : title,
      artist: json['artist']?.toString().trim().isNotEmpty == true
          ? json['artist'].toString().trim()
          : 'Fuente personal',
      album: json['album']?.toString().trim().isNotEmpty == true
          ? json['album'].toString().trim()
          : 'Mis fuentes',
      duration: Duration(milliseconds: durationMs.clamp(0, 86400000)),
      data: uri.toString(),
      uri: uri.toString(),
      artworkUri: json['artworkUrl']?.toString().trim().isNotEmpty == true
          ? json['artworkUrl'].toString().trim()
          : null,
    );
  }

  static Uri _validateStreamUri(String value) {
    final uri = _validateRemoteUri(value, label: 'audio');
    if (_isUnsupportedPageHost(uri.host)) {
      throw const OnlineMusicException(
        'Ese enlace es una pagina, no un stream de audio directo. '
        'Usa la busqueda de YouTube para reproducir videos.',
      );
    }
    return uri;
  }

  static Uri _validateRemoteUri(String value, {required String label}) {
    final uri = Uri.tryParse(value.trim());
    if (uri == null || !_isHttp(uri) || uri.host.isEmpty) {
      throw OnlineMusicException(
        'Introduce un enlace HTTP o HTTPS valido para $label.',
      );
    }
    return uri;
  }

  static bool _isHttp(Uri uri) => uri.scheme == 'https' || uri.scheme == 'http';

  static bool _isUnsupportedPageHost(String host) {
    final normalized = host.toLowerCase();
    return normalized == 'youtu.be' ||
        normalized == 'youtube.com' ||
        normalized.endsWith('.youtube.com') ||
        normalized == 'music.youtube.com';
  }

  static bool _isHlsManifest(String body) =>
      body.contains('#EXT-X-TARGETDURATION') ||
      body.contains('#EXT-X-STREAM-INF') ||
      body.contains('#EXT-X-MEDIA-SEQUENCE');

  static ({String title, String artist}) _splitTrackLabel(
    String? label,
    Uri uri,
  ) {
    final normalized = label?.trim() ?? '';
    if (normalized.isEmpty) {
      return (title: _titleFromUri(uri), artist: 'Fuente personal');
    }
    final separator = normalized.indexOf(' - ');
    if (separator <= 0 || separator >= normalized.length - 3) {
      return (title: normalized, artist: 'Fuente personal');
    }
    return (
      artist: normalized.substring(0, separator).trim(),
      title: normalized.substring(separator + 3).trim(),
    );
  }

  static String _titleFromUri(Uri uri) {
    final filename = uri.pathSegments.isEmpty ? '' : uri.pathSegments.last;
    final decoded = Uri.decodeComponent(filename);
    final title = p.basenameWithoutExtension(decoded).trim();
    return title.isEmpty ? 'Stream online' : title;
  }

  static int _stableOnlineId(String value) {
    var hash = 0x811c9dc5;
    for (final unit in value.codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & 0x7fffffff;
    }
    return -(hash == 0 ? 1 : hash);
  }
}

class OnlineMusicException implements Exception {
  const OnlineMusicException(this.message);

  final String message;

  @override
  String toString() => message;
}
