import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:vyonixmusic/app.dart';
import 'package:vyonixmusic/data/services/audio_handler.dart';
import 'package:vyonixmusic/data/services/newpipe_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final newPipeService = NewPipeService();
  final audioHandler = await AudioService.init(
    builder: () => VyonixAudioHandler(newPipeService: newPipeService),
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'com.example.vyonixmusic.playback',
      androidNotificationChannelName: 'Vyonix Music',
      androidNotificationChannelDescription:
          'Controles de reproduccion musical',
      androidNotificationOngoing: true,
      androidStopForegroundOnPause: true,
    ),
  );

  runApp(VyonixApp(audioHandler: audioHandler));
}
