import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:vyonixmusic/data/models/song.dart';

class LyricsRepository {
  LyricsRepository({HttpClient? httpClient})
    : _httpClient = httpClient ?? HttpClient();

  final HttpClient _httpClient;
  final Map<int, LyricResult> _cache = {};

  Future<LyricResult> loadLyrics(Song song) async {
    if (_cache.containsKey(song.id)) {
      return _cache[song.id]!;
    }

    final local = await _loadLocalLyrics(song);
    if (!local.isEmpty) {
      _cache[song.id] = local;
      return local;
    }

    final remote = await _loadRemoteLyrics(song);
    _cache[song.id] = remote;
    return remote;
  }

  Future<LyricResult> _loadLocalLyrics(Song song) async {
    final audioFile = File(song.data);
    if (!await audioFile.exists()) {
      return const LyricResult.none();
    }

    final base = p.withoutExtension(audioFile.path);
    final candidates = <String>[
      '$base.lrc',
      '$base.txt',
      '${audioFile.parent.path}/${p.basename(base)}.lrc',
      '${audioFile.parent.path}/${p.basename(base)}.txt',
    ];

    for (final candidate in candidates) {
      final file = File(candidate);
      if (!await file.exists()) continue;
      final raw = await file.readAsString();
      final parsed = _parse(raw);
      if (!parsed.isEmpty) {
        return parsed;
      }
    }

    return const LyricResult.none();
  }

  Future<LyricResult> _loadRemoteLyrics(Song song) async {
    try {
      final query = Uri.https('lrclib.net', '/api/search', {
        'q': '${song.title} ${song.artist}'.trim(),
      });

      final searchResponse = await _getJson(query);
      final searchItems = _asList(searchResponse);
      if (searchItems.isEmpty) return const LyricResult.none();

      final match = searchItems.firstWhere(
        (item) => _looksLikeTrackMatch(item, song),
        orElse: () => searchItems.first,
      );

      final lyricsPayload =
          match['syncedLyrics'] != null || match['plainLyrics'] != null
          ? match
          : await _getJson(
              Uri.https('lrclib.net', '/api/get/${_asString(match, ['id'])}'),
            );

      return _lyricsFromPayload(lyricsPayload);
    } catch (_) {
      return const LyricResult.none();
    }
  }

  Future<dynamic> _getJson(Uri uri) async {
    final request = await _httpClient.getUrl(uri);
    request.headers.set(
      HttpHeaders.userAgentHeader,
      'VyonixMusic/1.0 (+https://lrclib.net)',
    );
    final response = await request.close();
    final body = await response.transform(utf8.decoder).join();
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw HttpException('HTTP ${response.statusCode}', uri: uri);
    }
    return jsonDecode(body);
  }

  LyricResult _lyricsFromPayload(dynamic payload) {
    if (payload is List) {
      if (payload.isEmpty) return const LyricResult.none();
      return _lyricsFromPayload(payload.first);
    }

    if (payload is! Map) return const LyricResult.none();

    final map = payload.cast<String, dynamic>();
    final synced = _asString(map, const ['syncedLyrics', 'synced_lyrics']);
    final plain = _asString(map, const [
      'plainLyrics',
      'plain_lyrics',
      'lyrics',
    ]);

    if (synced.trim().isNotEmpty) {
      final parsed = _parseTimed(synced);
      if (!parsed.isEmpty) return parsed;
    }

    if (plain.trim().isNotEmpty) {
      final parsed = _parsePlain(plain);
      if (!parsed.isEmpty) return parsed;
    }

    return const LyricResult.none();
  }

  bool _looksLikeTrackMatch(Map<String, dynamic> item, Song song) {
    final title = _asString(item, const [
      'trackName',
      'track_name',
      'name',
      'title',
    ]).toLowerCase();
    final artist = _asString(item, const [
      'artistName',
      'artist_name',
      'artist',
    ]).toLowerCase();
    final durationMs = _asInt(item, const ['duration']);
    final titleOk = title.isEmpty || title.contains(song.title.toLowerCase());
    final artistOk =
        artist.isEmpty || artist.contains(song.artist.toLowerCase());
    final durationOk =
        durationMs == null ||
        (song.duration.inMilliseconds - durationMs).abs() < 15000;
    return titleOk && artistOk && durationOk;
  }

  List<Map<String, dynamic>> _asList(dynamic value) {
    if (value is List) {
      return value
          .whereType<Map>()
          .map((e) => e.cast<String, dynamic>())
          .toList(growable: false);
    }
    if (value is Map) {
      return [value.cast<String, dynamic>()];
    }
    return const [];
  }

  String _asString(Map<String, dynamic> map, List<String> keys) {
    for (final key in keys) {
      final value = map[key];
      if (value is String && value.trim().isNotEmpty) {
        return value.trim();
      }
    }
    return '';
  }

  int? _asInt(Map<String, dynamic> map, List<String> keys) {
    for (final key in keys) {
      final value = map[key];
      if (value is int) return value;
      if (value is String) {
        final parsed = int.tryParse(value);
        if (parsed != null) return parsed;
      }
    }
    return null;
  }

  LyricResult _parse(String raw) {
    final lines = raw
        .split(RegExp(r'\r?\n'))
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList(growable: false);

    if (lines.isEmpty) {
      return const LyricResult.none();
    }

    final timed = <LyricLine>[];
    final untimed = <String>[];
    final regex = RegExp(r'\[(\d{1,2}):(\d{2})(?:\.(\d{1,2}))?\]\s*(.*)');

    for (final line in lines) {
      final match = regex.firstMatch(line);
      if (match != null) {
        final minutes = int.tryParse(match.group(1) ?? '0') ?? 0;
        final seconds = int.tryParse(match.group(2) ?? '0') ?? 0;
        final hundredths = int.tryParse(match.group(3) ?? '0') ?? 0;
        final text = match.group(4)?.trim() ?? '';
        timed.add(
          LyricLine(
            timestamp: Duration(
              minutes: minutes,
              seconds: seconds,
              milliseconds: hundredths * 10,
            ),
            text: text.isEmpty ? ' ' : text,
          ),
        );
      } else {
        untimed.add(line);
      }
    }

    if (timed.isNotEmpty) {
      timed.sort((a, b) => a.timestamp.compareTo(b.timestamp));
      return LyricResult.timed(timed);
    }

    return LyricResult.plain(untimed);
  }

  LyricResult _parseTimed(String raw) {
    final parsed = _parse(raw);
    if (parsed.timed) return parsed;
    return const LyricResult.none();
  }

  LyricResult _parsePlain(String raw) {
    final parsed = _parse(raw);
    if (!parsed.timed) return parsed;
    return const LyricResult.none();
  }
}

class LyricResult {
  const LyricResult._(this.lines, this.timed);

  const LyricResult.none() : this._(const [], false);
  const LyricResult.plain(List<String> lines) : this._(lines, false);
  const LyricResult.timed(List<LyricLine> lines) : this._(lines, true);

  final List<Object> lines;
  final bool timed;

  bool get isEmpty => lines.isEmpty;

  int activeIndexAt(Duration position) {
    if (!timed || lines.isEmpty) return -1;
    final timedLines = lines.cast<LyricLine>();
    var low = 0;
    var high = timedLines.length - 1;
    var result = -1;
    while (low <= high) {
      final middle = low + ((high - low) >> 1);
      if (timedLines[middle].timestamp <= position) {
        result = middle;
        low = middle + 1;
      } else {
        high = middle - 1;
      }
    }
    return result;
  }
}

class LyricLine {
  const LyricLine({required this.timestamp, required this.text});

  final Duration timestamp;
  final String text;
}
