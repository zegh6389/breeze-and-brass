import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:noise_meter/noise_meter.dart';
import 'package:audio_session/audio_session.dart';
import 'tuner_service.dart';

class RealtimePracticeService {
  static final RealtimePracticeService _instance = RealtimePracticeService._internal();
  factory RealtimePracticeService() => _instance;
  RealtimePracticeService._internal();

  final TunerService _tunerService = TunerService();

  bool _isActive = false;
  String _targetNote = 'A';
  int _targetOctave = 4;
  DateTime? _sessionStart;

  // Running stats
  double _totalAccuracy = 0.0;
  int _noteCount = 0;
  int _correctNotes = 0;

  Function(String feedback, double accuracy, int streak)? onFeedback;
  Function(Map<String, dynamic> sessionStats)? onSessionStats;

  int _streak = 0;

  bool get isActive => _isActive;
  String get targetNote => _targetNote;
  int get targetOctave => _targetOctave;
  int get streak => _streak;

  void setTarget(String note, int octave) {
    _targetNote = note;
    _targetOctave = octave;
  }

  Future<void> startSession() async {
    if (_isActive) return;
    _isActive = true;
    _sessionStart = DateTime.now();
    _totalAccuracy = 0.0;
    _noteCount = 0;
    _correctNotes = 0;
    _streak = 0;

    await _tunerService.start();
    _tunerService.onPitchDetected = _onPitchDetected;
  }

  void _onPitchDetected(double freq, String note, int octave, double cents) {
    if (!_isActive) return;
    if (freq <= 0) return;

    _noteCount++;
    final centsAbs = cents.abs();
    // Within ±10 cents = correct note
    final isCorrect = (note == _targetNote && octave == _targetOctave && centsAbs < 10);

    if (isCorrect) {
      _correctNotes++;
      _streak++;
      final acc = _calculateAccuracy(centsAbs);
      _totalAccuracy += acc;
      onFeedback?.call('✓ Perfect!', acc, _streak);
    } else {
      _streak = 0;
      final direction = cents > 0 ? 'sharp ↑' : 'flat ↓';
      onFeedback?.call('$note$octave (need $_targetNote$_targetOctave, $direction)', 0, _streak);
    }
  }

  double _calculateAccuracy(double cents) {
    // 0 cents = 100%, 10 cents = 0%
    return ((10 - cents.abs()) / 10 * 100).clamp(0, 100);
  }

  void generateNewTarget() {
    final notes = ['C', 'D', 'E', 'F', 'G', 'A', 'B'];
    final octaves = [3, 4, 5];
    _targetNote = notes[DateTime.now().millisecond % notes.length];
    _targetOctave = octaves[DateTime.now().second % octaves.length];
  }

  Map<String, dynamic> getSessionStats() {
    final duration = _sessionStart != null
        ? DateTime.now().difference(_sessionStart!)
        : Duration.zero;
    return {
      'duration': duration,
      'totalNotes': _noteCount,
      'correctNotes': _correctNotes,
      'accuracy': _noteCount > 0 ? _totalAccuracy / _noteCount : 0.0,
      'streak': _streak,
    };
  }

  void endSession() {
    _isActive = false;
    _tunerService.stop();
    onSessionStats?.call(getSessionStats());
  }

  void dispose() {
    endSession();
    _tunerService.dispose();
  }
}
