import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vyonixmusic/data/repositories/video_history_repository.dart';

void main() {
  late VideoHistoryRepository repository;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    repository = VideoHistoryRepository();
  });

  test('restaura el punto de reproduccion guardado', () async {
    await repository.saveProgress(
      'video-1',
      const Duration(minutes: 2, seconds: 10),
      const Duration(minutes: 8),
    );

    expect(
      await repository.positionFor('video-1'),
      const Duration(minutes: 2, seconds: 10),
    );
  });

  test('limpia el progreso cuando el video termino', () async {
    await repository.saveProgress(
      'video-1',
      const Duration(minutes: 2),
      const Duration(minutes: 8),
    );
    await repository.saveProgress(
      'video-1',
      const Duration(minutes: 7, seconds: 58),
      const Duration(minutes: 8),
    );

    expect(await repository.positionFor('video-1'), Duration.zero);
  });

  test('conserva velocidad y repeticion entre sesiones', () async {
    await repository.saveSpeed(1.5);
    await repository.saveRepeatMode(2);

    expect(await repository.getSpeed(), 1.5);
    expect(await repository.getRepeatMode(), 2);
  });
}
