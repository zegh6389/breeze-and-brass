import 'package:flutter/material.dart';
import '../../core/services/looper_service.dart';

class SmartLooperScreen extends StatefulWidget {
  const SmartLooperScreen({super.key});

  @override
  State<SmartLooperScreen> createState() => _SmartLooperScreenState();
}

class _SmartLooperScreenState extends State<SmartLooperScreen> {
  final _looper = LooperService();
  bool _isPlaying = false;
  String? _fileName;
  Duration _position = Duration.zero;
  Duration _duration = const Duration(seconds: 4);

  @override
  void initState() {
    super.initState();
    _looper.onPositionChanged = (pos, dur) {
      if (mounted) setState(() {
        _position = pos;
        _duration = dur;
      });
    };
    _looper.onPlaybackStateChanged = (playing) {
      if (mounted) setState(() => _isPlaying = playing);
    };
  }

  Future<void> _loadFile() async {
    await _looper.loadFile();
    if (mounted) setState(() => _fileName = _looper.loadedFilePath?.split('/').last);
  }

  void _togglePlay() async {
    if (_isPlaying) {
      await _looper.pause();
    } else {
      await _looper.play();
    }
  }

  @override
  void dispose() {
    _looper.dispose();
    super.dispose();
  }

  String _formatDuration(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    final ms = (d.inMilliseconds.remainder(1000) ~/ 10).toString().padLeft(2, '0');
    return '$m:$s:$ms';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Smart Looper')),
      body: Column(
        children: [
          const SizedBox(height: 32),
          // Waveform placeholder
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 24),
            height: 120,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white12),
            ),
            child: CustomPaint(
              painter: _WaveformPainter(_position.inMilliseconds, _duration.inMilliseconds),
              size: const Size(double.infinity, 120),
            ),
          ),
          const SizedBox(height: 24),
          // File name
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              children: [
                const Icon(Icons.audio_file, color: Colors.white38),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _fileName ?? 'No file loaded',
                    style: TextStyle(
                      color: _fileName != null ? Colors.white70 : Colors.white24,
                      fontSize: 14,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // Time display
          Text(
            '${_formatDuration(_position)} / ${_formatDuration(_duration)}',
            style: const TextStyle(fontSize: 24, color: Colors.white70, fontWeight: FontWeight.w300),
          ),
          const SizedBox(height: 32),
          // Progress bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 4,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
              ),
              child: Slider(
                value: _duration.inMilliseconds > 0
                    ? (_position.inMilliseconds / _duration.inMilliseconds).clamp(0.0, 1.0)
                    : 0.0,
                onChanged: (v) async {
                  final newPos = Duration(milliseconds: (v * _duration.inMilliseconds).round());
                  await _looper.stop();
                  // Would need to add seek support in looper service
                  setState(() => _position = newPos);
                },
                activeColor: Theme.of(context).colorScheme.secondary,
                inactiveColor: Colors.white12,
              ),
            ),
          ),
          const Spacer(),
          // Controls
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Load file
              IconButton(
                onPressed: _loadFile,
                icon: const Icon(Icons.folder_open, size: 32),
                color: Colors.white54,
              ),
              const SizedBox(width: 24),
              // Play/Pause
              GestureDetector(
                onTap: _fileName != null ? _togglePlay : null,
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _fileName != null
                        ? Theme.of(context).colorScheme.secondary
                        : Colors.white12,
                    boxShadow: _fileName != null
                        ? [
                            BoxShadow(
                              color: Theme.of(context).colorScheme.secondary.withValues(alpha: 0.5),
                              blurRadius: 16,
                              spreadRadius: 2,
                            ),
                          ]
                        : null,
                  ),
                  child: Icon(
                    _isPlaying ? Icons.pause : Icons.play_arrow,
                    size: 36,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 24),
              // Stop
              IconButton(
                onPressed: () async {
                  await _looper.stop();
                  setState(() => _position = Duration.zero);
                },
                icon: const Icon(Icons.stop, size: 32),
                color: Colors.white54,
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Load an audio file to start looping',
            style: TextStyle(color: Colors.white24, fontSize: 12),
          ),
          const SizedBox(height: 48),
        ],
      ),
    );
  }
}

class _WaveformPainter extends CustomPainter {
  final int positionMs;
  final int durationMs;

  _WaveformPainter(this.positionMs, this.durationMs);

  @override
  void paint(Canvas canvas, Size size) {
    final playedPaint = Paint()
      ..color = const Color(0xFF00D9FF)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final unplayedPaint = Paint()
      ..color = Colors.white24
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final center = size.height / 2;
    final totalWidth = size.width;
    final playedWidth = durationMs > 0 ? (positionMs / durationMs) * totalWidth : 0.0;

    // Draw fake waveform bars
    const barCount = 40;
    final barWidth = totalWidth / barCount;

    for (var i = 0; i < barCount; i++) {
      final x = i * barWidth + barWidth / 2;
      // Pseudo-random height based on position
      final heightFactor = (i * 7 + 13) % 10 / 10;
      final barHeight = 8 + heightFactor * (size.height - 20);

      final paint = x < playedWidth ? playedPaint : unplayedPaint;
      canvas.drawLine(
        Offset(x, center - barHeight / 2),
        Offset(x, center + barHeight / 2),
        paint,
      );
    }

    // Playhead
    if (playedWidth > 0) {
      final playheadPaint = Paint()..color = Colors.white;
      canvas.drawLine(
        Offset(playedWidth, 0),
        Offset(playedWidth, size.height),
        playheadPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WaveformPainter old) =>
      old.positionMs != positionMs || old.durationMs != durationMs;
}
