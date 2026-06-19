import 'package:flutter/material.dart';
import '../domain/activity_state.dart';
import '../services/activity_service.dart';
import '../services/voice_service.dart';
import 'fall_detection_dialog.dart';

class ActivityMonitor extends StatefulWidget {
  const ActivityMonitor({super.key});

  @override
  State<ActivityMonitor> createState() => _ActivityMonitorState();
}

class _ActivityMonitorState extends State<ActivityMonitor> {
  final ActivityService _activityService = ActivityService();
  final VoiceService _voiceService = VoiceService();
  bool _isMonitoring = false;
  ActivityType? _currentActivity;

  @override
  void dispose() {
    _activityService.stop();
    _voiceService.dispose();
    super.dispose();
  }

  void _toggleMonitoring() {
    if (_isMonitoring) {
      _stopMonitoring();
    } else {
      _startMonitoring();
    }
  }

  void _startMonitoring() {
    _activityService.onActivityChanged = (snapshot) {
      _voiceService.announce(snapshot.type.announcement);
      if (mounted) {
        setState(() {
          _currentActivity = snapshot.type;
        });
      }
    };

    _activityService.onFallDetected = () {
      _voiceService.announce('Se ha detectado una caída');
      _showFallDialog();
    };

    _activityService.start();

    setState(() {
      _isMonitoring = true;
    });
  }

  void _stopMonitoring() {
    _activityService.stop();
    setState(() {
      _isMonitoring = false;
    });
  }

  void _showFallDialog() {
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => FallDetectionDialog(
        onConfirmed: () {
          Navigator.of(context).pop();
          _voiceService.announce('Qué bueno que estás bien');
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Monitor de Actividad',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                ElevatedButton.icon(
                  onPressed: _toggleMonitoring,
                  icon: Icon(_isMonitoring ? Icons.stop : Icons.play_arrow),
                  label: Text(_isMonitoring ? 'Detener' : 'Iniciar'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _isMonitoring ? Colors.red : Colors.green,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
            const Divider(),
            const SizedBox(height: 8),
            _buildActivityIndicator(),
          ],
        ),
      ),
    );
  }

  Widget _buildActivityIndicator() {
    final type = _currentActivity;
    if (type == null) {
      return const Text(
        'Presiona Iniciar para monitorear tu actividad',
        style: TextStyle(color: Colors.grey, fontSize: 14),
      );
    }

    IconData icon;
    Color color;
    switch (type) {
      case ActivityType.stationary:
        icon = Icons.accessibility_new;
        color = Colors.grey;
      case ActivityType.walking:
        icon = Icons.directions_walk;
        color = Colors.blue;
      case ActivityType.running:
        icon = Icons.directions_run;
        color = Colors.green;
      case ActivityType.fallen:
        icon = Icons.warning;
        color = Colors.red;
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 40, color: color),
        const SizedBox(width: 16),
        Text(
          type.label,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }
}
