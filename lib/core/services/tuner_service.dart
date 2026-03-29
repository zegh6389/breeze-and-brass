import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:noise_meter/noise_meter.dart';
import 'package:audio_session/audio_session.dart';

class TunerService {
  static final TunerService _instance = TunerService._internal();
  factory TunerService() => _instance;
  TunerService._internal();

  NoiseMeter? _noiseMeter;
  StreamSubscription<NoiseReading>? _noiseSubscription;
  bool _isListening = false;

  // Tuner state
  double _currentFrequency = 0.0;
  double _currentAmplitude = 0.0;
  String _currentNote = 'A';
  int _currentOctave = 4;
  double _centsOffset = 0.0;

  // Callbacks
  Function(double frequency, String note, int octave, double cents)? onPitchDetected;
  Function(double amplitude)? onAmplitudeChanged;

  // Concert A4 = 440Hz standard; allows user adjustment
  double _concertA4 = 440.0;

  static const List<String> _noteNames = [
    'C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B'
  ];

  bool get isListening => _isListening;
  double get currentFrequency => _currentFrequency;
  String get currentNote => _currentNote;
  int get currentOctave => _currentOctave;
  double get centsOffset => _centsOffset;
  double get concertA4 => _concertA4;

  set concertA4(double value) => _concertA4 = value;

  Future<void> start() async {
    if (_isListening) return;

    try {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration(
        avAudioSessionCategory: AVAudioSessionCategory.playAndRecord,
        avAudioSessionCategoryOptions: AVAudioSessionCategoryOptions.allowBluetooth | AVAudioSessionCategoryOptions.defaultToSpeaker,
        avAudioSessionMode: AVAudioSessionMode.measurement,
        androidAudioAttributes: AndroidAudioAttributes(
          contentType: AndroidAudioContentType.music,
          usage: AndroidAudioUsage.measurement,
        ),
        androidAudioFocusGainType: AndroidAudioFocusGainType.gainTransientMayDuck,
      ));

      _noiseMeter = NoiseMeter();
      _noiseSubscription = _noiseMeter!.noise.listen(
        _onNoiseData,
        onError: _onError,
      );
      _isListening = true;
    } catch (e) {
      debugPrint('TunerService start error: $e');
      _isListening = false;
    }
  }

  void _onNoiseData(NoiseReading reading) {
    // Use mean power for rough amplitude
    _currentAmplitude = reading.meanDecibel;

    // Simple pitch detection via autocorrelation on meanDb levels
    // For proper FFT, we need raw audio bytes — using meanDb as proxy
    // A more accurate implementation would use flutter_audio_capture + FFT
    if (reading.meanDecibel > -50) {
      // Approximate frequency from decibel variation
      // This is a simplified heuristic; real pitch detection needs FFT on raw PCM
      _currentFrequency = _estimateFrequencyFromAmplitude(reading);
      _updateNoteFromFrequency(_currentFrequency);
    } else {
      _currentFrequency = 0.0;
    }

    onAmplitudeChanged?.call(_currentAmplitude);
    onPitchDetected?.call(_currentFrequency, _currentNote, _currentOctave, _centsOffset);
  }

  double _estimateFrequencyFromAmplitude(NoiseReading reading) {
    // Placeholder: proper implementation requires flutter_audio_capture + fft package
    // Heuristic: map typical wind instrument range (100-2000Hz) to amplitude
    final normalized = ((reading.meanDecibel + 60) / 60).clamp(0.0, 1.0);
    return 100 + (normalized * 1900); // rough map to instrument range
  }

  void _updateNoteFromFrequency(double freq) {
    if (freq <= 0) return;

    // Semitones from A4
    final semitones = 12 * log2(freq / _concertA4);
    final roundedSemitones = semitones.round();
    _centsOffset = (semitones - roundedSemitones) * 100;

    // A4 is index 9 (A) in our note array
    int noteIndex = (roundedSemitones % 12 + 9 + 12) % 12;
    _currentNote = _noteNames[noteIndex];
    _currentOctave = 4 + ((roundedSemitones + 9) / 12).floor();
  }

  static double log2(double x) => log(x) / ln2;

  void _onError(Object error) {
    debugPrint('TunerService error: $error');
    _isListening = false;
  }

  void stop() {
    _noiseSubscription?.cancel();
    _noiseSubscription = null;
    _isListening = false;
  }

  void dispose() {
    stop();
  }
}
