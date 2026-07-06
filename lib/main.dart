import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:vyonixmusic/app.dart';
import 'package:vyonixmusic/data/services/audio_handler.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final audioHandler = await AudioService.init(
    builder: () => VyonixAudioHandler(),
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'com.example.vyonixmusic.playback',
      androidNotificationChannelName: 'Vyonix Music',
      androidNotificationChannelDescription:
          'Controles de reproducción musical',
      androidNotificationOngoing: true,
      androidStopForegroundOnPause: true,
    ),
  );

  runApp(VyonixApp(audioHandler: audioHandler));
}
