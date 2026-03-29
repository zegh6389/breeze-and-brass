import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:audioplayers/audioplayers.dart';

class MetronomeService {
  static final MetronomeService _instance = MetronomeService._internal();
  factory MetronomeService() => _instance;
  MetronomeService._internal();

  Timer? _timer;
  bool _isPlaying = false;
  int _bpm = 120;
  int _beatsPerMeasure = 4;
  int _currentBeat = 0;

  final AudioPlayer _clickPlayer = AudioPlayer();
  final AudioPlayer _accentPlayer = AudioPlayer();

  Function(int beat, bool isAccent)? onBeat;

  bool get isPlaying => _isPlaying;
  int get bpm => _bpm;
  int get beatsPerMeasure => _beatsPerMeasure;
  int get currentBeat => _currentBeat;

  set bpm(int value) => _bpm = value.clamp(20, 300);
  set beatsPerMeasure(int value) => _beatsPerMeasure = value.clamp(1, 16);

  Future<void> init() async {
    await _clickPlayer.setSource(AssetSource('audio/click.wav'));
    await _accentPlayer.setSource(AssetSource('audio/accent.wav'));
    await _clickPlayer.setReleaseMode(ReleaseMode.stop);
    await _accentPlayer.setReleaseMode(ReleaseMode.stop);
  }

  Future<void> start() async {
    if (_isPlaying) return;
    await init();
    _isPlaying = true;
    _currentBeat = 0;
    _scheduleNextBeat();
  }

  void _scheduleNextBeat() {
    if (!_isPlaying) return;

    final intervalMs = (60000 / _bpm).round();
    _timer = Timer(Duration(milliseconds: intervalMs), () {
      _tick();
    });
  }

  Future<void> _tick() async {
    if (!_isPlaying) return;

    _currentBeat = (_currentBeat % _beatsPerMeasure) + 1;
    final isAccent = _currentBeat == 1;

    if (isAccent) {
      await _accentPlayer.stop();
      await _accentPlayer.resume();
    } else {
      await _clickPlayer.stop();
      await _clickPlayer.resume();
    }

    onBeat?.call(_currentBeat, isAccent);
    _scheduleNextBeat();
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
    _isPlaying = false;
    _currentBeat = 0;
  }

  void dispose() {
    stop();
    _clickPlayer.dispose();
    _accentPlayer.dispose();
  }
}
