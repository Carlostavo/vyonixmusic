import 'package:flutter_test/flutter_test.dart';
import 'package:vyonixmusic/data/repositories/lyrics_repository.dart';

void main() {
  final lyrics = LyricResult.timed(const [
    LyricLine(timestamp: Duration(seconds: 5), text: 'Primera'),
    LyricLine(timestamp: Duration(seconds: 30), text: 'Segunda'),
    LyricLine(timestamp: Duration(minutes: 2), text: 'Tercera'),
    LyricLine(timestamp: Duration(minutes: 4), text: 'Cuarta'),
  ]);

  test('encuentra la linea activa al avanzar varios minutos', () {
    expect(lyrics.activeIndexAt(const Duration(minutes: 3)), 2);
    expect(lyrics.activeIndexAt(const Duration(minutes: 4, seconds: 20)), 3);
  });

  test('encuentra la linea activa al retroceder', () {
    expect(lyrics.activeIndexAt(const Duration(seconds: 32)), 1);
    expect(lyrics.activeIndexAt(const Duration(seconds: 4)), -1);
  });
}
