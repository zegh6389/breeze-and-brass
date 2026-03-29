import 'dart:async';
import 'dart:math';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

class AudioService {
  static final AudioService _instance = AudioService._internal();
  factory AudioService() => _instance;
  AudioService._internal();

  final AudioPlayer _player = AudioPlayer();
  final AudioPlayer _clickPlayer = AudioPlayer();
  bool _isInitialized = false;

  Future<void> init() async {
    if (_isInitialized) return;
    await _player.setReleaseMode(ReleaseMode.stop);
    await _clickPlayer.setReleaseMode(ReleaseMode.stop);
    _isInitialized = true;
  }

  Future<void> playAsset(String assetPath) async {
    await init();
    await _player.play(AssetSource(assetPath));
  }

  Future<void> playClick() async {
    await init();
    // Generate a click tone programmatically using a short beep
    await _clickPlayer.play(
      AssetSource('audio/click.wav'),
      mode: PlayerMode.lowLatency,
    );
  }

  Future<void> playAccent() async {
    await init();
    await _clickPlayer.play(
      AssetSource('audio/accent.wav'),
      mode: PlayerMode.lowLatency,
    );
  }

  Future<void> stop() async {
    await _player.stop();
    await _clickPlayer.stop();
  }

  void dispose() {
    _player.dispose();
    _clickPlayer.dispose();
  }
}
