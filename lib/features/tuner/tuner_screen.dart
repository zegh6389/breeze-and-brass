import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../core/services/tuner_service.dart';

class TunerScreen extends StatefulWidget {
  const TunerScreen({super.key});

  @override
  State<TunerScreen> createState() => _TunerScreenState();
}

class _TunerScreenState extends State<TunerScreen> {
  final _tuner = TunerService();
  bool _isListening = false;
  String _note = '-';
  int _octave = 4;
  double _cents = 0.0;
  double _frequency = 0.0;
  double _amplitude = -60.0;

  // Concert A4 reference
  double _concertA4 = 440.0;

  @override
  void initState() {
    super.initState();
    _tuner.onPitchDetected = (freq, note, octave, cents) {
      if (mounted) {
        setState(() {
          _frequency = freq;
          _note = note;
          _octave = octave;
          _cents = cents;
        });
      }
    };
    _tuner.onAmplitudeChanged = (amp) {
      if (mounted) setState(() => _amplitude = amp);
    };
  }

  Future<void> _toggle() async {
    if (_isListening) {
      _tuner.stop();
    } else {
      final status = await Permission.microphone.request();
      if (status.isGranted) {
        await _tuner.start();
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Microphone permission required')),
          );
        }
      }
    }
    if (mounted) setState(() => _isListening = !_isListening);
  }

  Color _getCentsColor(double cents) {
    final abs = cents.abs();
    if (abs < 5) return Colors.green;
    if (abs < 10) return Colors.lightGreen;
    if (abs < 20) return Colors.orange;
    return Colors.red;
  }

  @override
  void dispose() {
    _tuner.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tuner'),
        actions: [
          IconButton(
            icon: const Icon(Icons.speed),
            tooltip: 'Concert A4: $_concertA4 Hz',
            onPressed: () => _showConcertDialog(),
          ),
        ],
      ),
      body: Column(
        children: [
          const SizedBox(height: 32),
          // Note display
          Text(
            _note,
            style: TextStyle(
              fontSize: 120,
              fontWeight: FontWeight.w100,
              color: _cents.abs() < 10 ? Colors.green : Colors.white70,
            ),
          ),
          Text(
            '$_octave',
            style: const TextStyle(fontSize: 40, color: Colors.white54),
          ),
          const SizedBox(height: 16),
          // Frequency
          Text(
            _frequency > 0 ? '${_frequency.toStringAsFixed(1)} Hz' : '-- Hz',
            style: const TextStyle(fontSize: 18, color: Colors.white54),
          ),
          const SizedBox(height: 32),
          // Cents indicator
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _cents > 0 ? '↑ ${_cents.toStringAsFixed(0)}' : (_cents < 0 ? '↓ ${_cents.abs().toStringAsFixed(0)}' : '✓'),
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: _getCentsColor(_cents),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text('cents', style: TextStyle(color: Colors.white38, fontSize: 14)),
                  ],
                ),
                const SizedBox(height: 8),
                // Visual cents bar
                Container(
                  height: 8,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(4),
                    color: Colors.white12,
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final width = constraints.maxWidth;
                      final center = width / 2;
                      // Map cents (-50 to +50) to width
                      final offset = (_cents.clamp(-50, 50) / 50) * center;
                      return Stack(
                        children: [
                          // Center mark
                          Positioned(
                            left: center - 1,
                            top: 0,
                            bottom: 0,
                            child: Container(width: 2, color: Colors.white30),
                          ),
                          // Indicator
                          Positioned(
                            left: (center + offset - 4).clamp(0, width - 8),
                            child: Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: _getCentsColor(_cents),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: const [
                    Text('-50', style: TextStyle(color: Colors.white24, fontSize: 10)),
                    Text('0', style: TextStyle(color: Colors.white24, fontSize: 10)),
                    Text('+50', style: TextStyle(color: Colors.white24, fontSize: 10)),
                  ],
                ),
              ],
            ),
          ),
          const Spacer(),
          // Amplitude meter
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Amplitude: ${_amplitude.toStringAsFixed(0)} dB',
                  style: const TextStyle(color: Colors.white38, fontSize: 12),
                ),
                const SizedBox(height: 4),
                LinearProgressIndicator(
                  value: ((_amplitude + 60) / 60).clamp(0.0, 1.0),
                  backgroundColor: Colors.white12,
                  valueColor: AlwaysStoppedAnimation(
                    _amplitude > -30 ? Colors.green : Colors.orange,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 48),
          // Start/Stop
          Padding(
            padding: const EdgeInsets.only(bottom: 48),
            child: GestureDetector(
              onTap: _toggle,
              child: Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _isListening ? Colors.red : Theme.of(context).colorScheme.primary,
                  boxShadow: [
                    BoxShadow(
                      color: (_isListening ? Colors.red : Theme.of(context).colorScheme.primary)
                          .withValues(alpha: 0.5),
                      blurRadius: 20,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Icon(
                  _isListening ? Icons.mic : Icons.mic_none,
                  size: 40,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showConcertDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Concert A4'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Current: ${_concertA4.toStringAsFixed(0)} Hz'),
            Slider(
              value: _concertA4,
              min: 420,
              max: 460,
              divisions: 40,
              label: '${_concertA4.toStringAsFixed(0)} Hz',
              onChanged: (v) {
                setState(() => _concertA4 = v);
                _tuner.concertA4 = v;
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              _concertA4 = 440.0;
              _tuner.concertA4 = 440.0;
              Navigator.pop(ctx);
            },
            child: const Text('Reset to 440'),
          ),
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Done')),
        ],
      ),
    );
  }
}
