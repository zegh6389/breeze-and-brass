import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:path_provider/path_provider.dart';
import 'package:file_picker/file_picker.dart';

class LooperService {
  static final LooperService _instance = LooperService._internal();
  factory LooperService() => _instance;
  LooperService._internal();

  final AudioPlayer _player = AudioPlayer();
  final AudioPlayer _recorder = AudioPlayer();

  bool _isPlaying = false;
  bool _isRecording = false;
  String? _loadedFilePath;
  Duration _loopDuration = const Duration(seconds: 4);
  Duration _position = Duration.zero;

  Function(Duration position, Duration duration)? onPositionChanged;
  Function(bool isPlaying)? onPlaybackStateChanged;

  bool get isPlaying => _isPlaying;
  bool get isRecording => _isRecording;
  String? get loadedFilePath => _loadedFilePath;
  Duration get loopDuration => _loopDuration;
  Duration get position => _position;

  Future<void> loadFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.audio,
        allowMultiple: false,
      );

      if (result != null && result.files.isNotEmpty) {
        final path = result.files.first.path;
        if (path != null) {
          _loadedFilePath = path;
          await _player.setSourceDeviceFile(path);
          final duration = await _player.getDuration();
          if (duration != null) {
            _loopDuration = duration;
          }
        }
      }
    } catch (e) {
      debugPrint('LooperService loadFile error: $e');
    }
  }

  Future<void> play() async {
    if (_loadedFilePath == null) return;
    await _player.setReleaseMode(ReleaseMode.loop);
    await _player.resume();
    _isPlaying = true;
    _player.onPositionChanged.listen((pos) {
      _position = pos;
      onPositionChanged?.call(pos, _loopDuration);
    });
    onPlaybackStateChanged?.call(true);
  }

  Future<void> pause() async {
    await _player.pause();
    _isPlaying = false;
    onPlaybackStateChanged?.call(false);
  }

  Future<void> stop() async {
    await _player.stop();
    await _player.seek(Duration.zero);
    _isPlaying = false;
    _position = Duration.zero;
    onPlaybackStateChanged?.call(false);
  }

  void setLoopDuration(Duration d) => _loopDuration = d;

  void dispose() {
    _player.dispose();
    _recorder.dispose();
  }
}
