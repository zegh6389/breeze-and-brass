import 'dart:async';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../core/services/realtime_practice_service.dart';

class RealtimePracticeScreen extends StatefulWidget {
  const RealtimePracticeScreen({super.key});

  @override
  State<RealtimePracticeScreen> createState() => _RealtimePracticeScreenState();
}

class _RealtimePracticeScreenState extends State<RealtimePracticeScreen> {
  final _service = RealtimePracticeService();

  bool _isActive = false;
  String _feedback = 'Press start to begin';
  double _accuracy = 0.0;
  int _streak = 0;
  int _totalNotes = 0;
  int _correctNotes = 0;
  Duration _sessionDuration = Duration.zero;
  Timer? _sessionTimer;
  DateTime? _startTime;

  @override
  void initState() {
    super.initState();
    _service.onFeedback = (fb, acc, streak) {
      if (mounted) {
        setState(() {
          _feedback = fb;
          _accuracy = acc;
          _streak = streak;
        });
      }
    };
    _service.onSessionStats = (stats) {
      if (mounted) {
        setState(() {
          _totalNotes = stats['totalNotes'] as int;
          _correctNotes = stats['correctNotes'] as int;
          _sessionDuration = stats['duration'] as Duration;
        });
      }
    };
  }

  Future<void> _toggleSession() async {
    if (_isActive) {
      _service.endSession();
      _sessionTimer?.cancel();
      _sessionTimer = null;
    } else {
      final status = await Permission.microphone.request();
      if (!status.isGranted) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Microphone permission required')),
          );
        }
        return;
      }
      await _service.startSession();
      _startTime = DateTime.now();
      _sessionTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted && _startTime != null) {
          setState(() => _sessionDuration = DateTime.now().difference(_startTime!));
        }
      });
    }
    if (mounted) setState(() => _isActive = !_isActive);
  }

  void _newTarget() {
    _service.generateNewTarget();
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _service.dispose();
    _sessionTimer?.cancel();
    super.dispose();
  }

  String _formatDuration(Duration d) {
    final m = d.inMinutes.toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Color _getFeedbackColor(String fb) {
    if (fb.startsWith('✓')) return Colors.green;
    if (fb.contains('sharp') || fb.contains('flat')) return Colors.orange;
    return Colors.red;
  }

  @override
  Widget build(BuildContext context) {
    final target = '${_service.targetNote}${_service.targetOctave}';

    return Scaffold(
      appBar: AppBar(title: const Text('Realtime Practice')),
      body: Column(
        children: [
          const SizedBox(height: 24),
          // Target note
          const Text(
            'PLAY THIS NOTE',
            style: TextStyle(color: Colors.white38, fontSize: 12, letterSpacing: 2),
          ),
          const SizedBox(height: 8),
          Text(
            target,
            style: const TextStyle(
              fontSize: 80,
              fontWeight: FontWeight.w100,
              color: Color(0xFF51CF66),
            ),
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: _newTarget,
            icon: const Icon(Icons.refresh, size: 16),
            label: const Text('New Target'),
            style: TextButton.styleFrom(foregroundColor: Colors.white38),
          ),
          const SizedBox(height: 32),
          // Feedback
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 24),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: _getFeedbackColor(_feedback).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: _getFeedbackColor(_feedback).withValues(alpha: 0.3),
              ),
            ),
            child: Text(
              _feedback,
              style: TextStyle(
                fontSize: 18,
                color: _getFeedbackColor(_feedback),
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 24),
          // Stats
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              children: [
                _StatBox(
                  label: 'Streak',
                  value: '$_streak',
                  color: Colors.orange,
                ),
                const SizedBox(width: 12),
                _StatBox(
                  label: 'Accuracy',
                  value: _totalNotes > 0
                      ? '${(_correctNotes / _totalNotes * 100).toStringAsFixed(0)}%'
                      : '-%',
                  color: const Color(0xFF51CF66),
                ),
                const SizedBox(width: 12),
                _StatBox(
                  label: 'Time',
                  value: _formatDuration(_sessionDuration),
                  color: const Color(0xFF6C63FF),
                ),
              ],
            ),
          ),
          const Spacer(),
          // Start/Stop
          Padding(
            padding: const EdgeInsets.only(bottom: 48),
            child: GestureDetector(
              onTap: _toggleSession,
              child: Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _isActive ? Colors.red : Theme.of(context).colorScheme.primary,
                  boxShadow: [
                    BoxShadow(
                      color: (_isActive ? Colors.red : Theme.of(context).colorScheme.primary)
                          .withValues(alpha: 0.5),
                      blurRadius: 20,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Icon(
                  _isActive ? Icons.stop : Icons.mic,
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

class _StatBox extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatBox({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(
          children: [
            Text(value, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: color)),
            Text(label, style: const TextStyle(color: Colors.white38, fontSize: 11)),
          ],
        ),
      ),
    );
  }
}
