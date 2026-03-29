import 'package:flutter/material.dart';
import '../../core/services/metronome_service.dart';

class MetronomeScreen extends StatefulWidget {
  const MetronomeScreen({super.key});

  @override
  State<MetronomeScreen> createState() => _MetronomeScreenState();
}

class _MetronomeScreenState extends State<MetronomeScreen> {
  final _metronome = MetronomeService();
  int _bpm = 120;
  int _beats = 4;
  int _currentBeat = 0;
  bool _isPlaying = false;

  final List<Color> _beatColors = [
    Colors.red,
    Colors.white70,
    Colors.white70,
    Colors.white70,
  ];

  @override
  void initState() {
    super.initState();
    _metronome.onBeat = (beat, isAccent) {
      setState(() => _currentBeat = beat);
    };
  }

  void _toggle() async {
    if (_isPlaying) {
      _metronome.stop();
    } else {
      _metronome.bpm = _bpm;
      _metronome.beatsPerMeasure = _beats;
      await _metronome.start();
    }
    setState(() => _isPlaying = !_isPlaying);
  }

  @override
  void dispose() {
    _metronome.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Metronome')),
      body: Column(
        children: [
          const Spacer(),
          // Beat indicator
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(_beats, (i) {
              final isActive = _isPlaying && _currentBeat == i + 1;
              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 8),
                width: isActive ? 40 : 30,
                height: isActive ? 40 : 30,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isActive
                      ? _beatColors[i % _beatColors.length]
                      : Colors.white24,
                  boxShadow: isActive
                      ? [BoxShadow(color: _beatColors[i % _beatColors.length].withValues(alpha: 0.8), blurRadius: 12, spreadRadius: 2)]
                      : null,
                ),
              );
            }),
          ),
          const SizedBox(height: 48),
          // BPM display
          Text(
            '$_bpm',
            style: const TextStyle(fontSize: 96, fontWeight: FontWeight.w100),
          ),
          const Text('BPM', style: TextStyle(fontSize: 16, color: Colors.white54)),
          const SizedBox(height: 32),
          // BPM Slider
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Slider(
              value: _bpm.toDouble(),
              min: 20,
              max: 300,
              divisions: 280,
              activeColor: Theme.of(context).colorScheme.primary,
              onChanged: (v) => setState(() => _bpm = v.round()),
            ),
          ),
          const SizedBox(height: 16),
          // Time signature
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('Beats: ', style: TextStyle(color: Colors.white70)),
              ...List.generate(8, (i) {
                final b = i + 1;
                return GestureDetector(
                  onTap: () => setState(() => _beats = b),
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: _beats == b ? Theme.of(context).colorScheme.primary : Colors.white24,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text('$b', style: const TextStyle(fontWeight: FontWeight.bold)),
                  ),
                );
              }),
            ],
          ),
          const Spacer(),
          // Play/Stop button
          Padding(
            padding: const EdgeInsets.only(bottom: 48),
            child: GestureDetector(
              onTap: _toggle,
              child: Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Theme.of(context).colorScheme.primary,
                  boxShadow: [
                    BoxShadow(
                      color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.5),
                      blurRadius: 20,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Icon(
                  _isPlaying ? Icons.stop : Icons.play_arrow,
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
}
