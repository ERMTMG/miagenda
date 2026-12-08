import 'package:flutter/foundation.dart';
import 'package:audioplayers/audioplayers.dart';

class Sounds {
  Sounds._();

  static final AudioPlayer _player = AudioPlayer();

  static const String taskCompleted = '../assets/sounds/task_completed.mp3';

  static Future<void> playTaskCompleted() async {
    try {
      await _player.stop();
      await _player.setVolume(1.0);
      await _player.play(AssetSource(taskCompleted));
      debugPrint('[Sounds] Reproduciendo $taskCompleted');
    } catch (e, st) {
      debugPrint('[Sounds] Error al reproducir $taskCompleted: $e');
      debugPrint('$st');
    }
  }

  static Future<void> stop() async {
    try {
      await _player.stop();
    } catch (e) {
      debugPrint('[Sounds] Error al parar el audio: $e');
    }
  }
}