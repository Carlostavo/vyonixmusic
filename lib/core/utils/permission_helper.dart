import 'dart:io';

import 'package:on_audio_query/on_audio_query.dart';
import 'package:permission_handler/permission_handler.dart';

class PermissionHelper {
  PermissionHelper._();

  static Future<bool> requestMediaPermissions() async {
    if (Platform.isAndroid) {
      final audioStatus = await Permission.audio.request();
      if (audioStatus.isGranted) return true;

      final storageStatus = await Permission.storage.request();
      return storageStatus.isGranted;
    }

    if (Platform.isIOS) {
      final status = await Permission.mediaLibrary.request();
      return status.isGranted || status.isLimited;
    }

    return false;
  }

  static Future<bool> checkAndRequest(OnAudioQuery audioQuery) async {
    final hasPermission = await audioQuery.permissionsStatus();
    if (hasPermission) return true;
    return audioQuery.permissionsRequest();
  }
}
