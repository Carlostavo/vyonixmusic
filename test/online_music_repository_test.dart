import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vyonixmusic/data/repositories/online_music_repository.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('guarda y recupera una fuente de audio personal', () async {
    final repository = OnlineMusicRepository();

    final created = await repository.addTrack(
      url: 'https://media.example.com/music/neon-signal.mp3',
      title: 'Neon Signal',
      artist: 'Vyonix Artist',
      artworkUrl: 'https://media.example.com/covers/neon.jpg',
    );
    final restored = await repository.loadLibrary();

    expect(created.id, isNegative);
    expect(created.isOnline, isTrue);
    expect(restored, hasLength(1));
    expect(restored.single.title, 'Neon Signal');
    expect(restored.single.artist, 'Vyonix Artist');
    expect(
      restored.single.artworkUri,
      'https://media.example.com/covers/neon.jpg',
    );
  });

  test('importa metadatos y enlaces relativos desde una lista M3U', () async {
    final repository = OnlineMusicRepository(
      client: MockClient((request) async {
        expect(request.url, Uri.parse('https://radio.example.com/list.m3u'));
        return http.Response('''
#EXTM3U
#EXTINF:185,Vyonix Artist - Neon Signal
tracks/neon.mp3
#EXTINF:-1,Live Station
https://stream.example.com/live.mp3
''', 200);
      }),
    );

    final count = await repository.importPlaylist(
      'https://radio.example.com/list.m3u',
    );
    final tracks = await repository.loadLibrary();

    expect(count, 2);
    expect(tracks, hasLength(2));
    expect(tracks.first.title, 'Neon Signal');
    expect(tracks.first.artist, 'Vyonix Artist');
    expect(tracks.first.duration, const Duration(seconds: 185));
    expect(tracks.first.uri, 'https://radio.example.com/tracks/neon.mp3');
    expect(tracks.last.title, 'Live Station');
  });

  test('quita una fuente persistida', () async {
    final repository = OnlineMusicRepository();
    final song = await repository.addTrack(
      url: 'https://media.example.com/song.mp3',
      title: 'Song',
    );

    await repository.removeTrack(song.id);

    expect(await repository.loadLibrary(), isEmpty);
  });

  test('rechaza paginas que no son streams directos', () async {
    final repository = OnlineMusicRepository();

    expect(
      () => repository.addTrack(
        url: 'https://www.youtube.com/watch?v=example',
        title: 'Pagina',
      ),
      throwsA(isA<OnlineMusicException>()),
    );
  });

  test('newPipeAvailable es false fuera de Android', () {
    final repository = OnlineMusicRepository();
    expect(repository.newPipeAvailable, isFalse);
  });
}
