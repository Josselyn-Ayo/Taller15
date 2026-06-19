import 'package:flutter/material.dart';
import 'dart:async';
import '../../../auth/data/datasources/accelerometer_datasource.dart';
import '../../../auth/domain/entities/step_data.dart';
import '../../../../features/activity/services/voice_service.dart';
import '../../../../features/activity/presentation/fall_detection_dialog.dart';

class StepCounterWidget extends StatefulWidget {
  const StepCounterWidget({super.key});

  @override
  State<StepCounterWidget> createState() => _StepCounterWidgetState();
}

class _StepCounterWidgetState extends State<StepCounterWidget> {
  final AccelerometerDataSource _dataSource = AccelerometerDataSourceImpl();
  final VoiceService _voiceService = VoiceService();

  StreamSubscription<StepData>? _subscription;
  StepData? _currentData;
  bool _isTracking = false;

  // Estado actual recibido del sensor
  ActivityType? _currentActivity;
  // Último estado anunciado por voz
  ActivityType? _lastAnnouncedActivity;
  // Timer de debounce (2 segundos de estabilidad)
  Timer? _debounceTimer;
  // Cooldown para no repetir el mismo mensaje (5 segundos)
  DateTime? _lastAnnouncementTime;
  static const _announcementCooldown = Duration(seconds: 5);

  // Caída
  bool _fallCooldown = false;

  @override
  void dispose() {
    _subscription?.cancel();
    _debounceTimer?.cancel();
    _voiceService.dispose();
    super.dispose();
  }

  void _toggleTracking() {
    if (_isTracking) {
      _stopTracking();
    } else {
      _startTracking();
    }
  }

  Future<void> _startTracking() async {
    try {
      final hasPermission = await _dataSource.requestPermissions();
      if (!hasPermission) {
        _showError('Permisos de sensores denegados');
        return;
      }

      await _dataSource.startCounting();
      await _voiceService.init();

      _currentActivity = null;
      _lastAnnouncedActivity = null;

      _subscription = _dataSource.stepStream.listen(
        (data) {
          if (!mounted) return;
          setState(() {
            _currentData = data;
          });
          _processActivityChange(data.activityType);
          _checkFall(data);
        },
        onError: (error) {
          print('Error en stream: $error');
        },
      );

      setState(() {
        _isTracking = true;
      });
    } catch (e) {
      _showError('Error: $e');
    }
  }

  void _processActivityChange(ActivityType newType) {
    // Si es el mismo estado que ya tenemos, no hacer nada
    if (newType == _currentActivity) return;

    // Cancelar timer anterior
    _debounceTimer?.cancel();

    // Actualizar estado actual
    _currentActivity = newType;

    // Iniciar nuevo timer de 2 segundos
    _debounceTimer = Timer(const Duration(seconds: 2), () {
      _announceIfNeeded(newType);
    });
  }

  void _announceIfNeeded(ActivityType type) {
    // Si es el mismo que ya anunciamos, verificar cooldown
    if (type == _lastAnnouncedActivity) {
      if (_lastAnnouncementTime != null) {
        final elapsed = DateTime.now().difference(_lastAnnouncementTime!);
        if (elapsed < _announcementCooldown) return;
      }
    }

    _lastAnnouncedActivity = type;
    _lastAnnouncementTime = DateTime.now();
    _voiceService.announce(_getAnnouncement(type));
  }

  String _getAnnouncement(ActivityType type) {
    switch (type) {
      case ActivityType.walking:
        return 'Estás caminando';
      case ActivityType.running:
        return 'Estás corriendo';
      case ActivityType.stationary:
        return 'Te has detenido';
    }
  }

  void _checkFall(StepData data) {
    if (_fallCooldown) return;
    if (data.magnitude > 25.0) {
      _fallCooldown = true;
      _voiceService.announce('Se ha detectado una caída');
      _showFallDialog();
      Future.delayed(const Duration(seconds: 30), () {
        _fallCooldown = false;
      });
    }
  }

  void _stopTracking() async {
    _debounceTimer?.cancel();
    await _dataSource.stopCounting();
    _subscription?.cancel();

    if (mounted) {
      setState(() {
        _isTracking = false;
      });
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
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
    final type = _currentActivity;
    final magnitude = _currentData?.magnitude ?? 0.0;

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
                  'Contador de Pasos',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                ElevatedButton.icon(
                  onPressed: _toggleTracking,
                  icon: Icon(_isTracking ? Icons.stop : Icons.play_arrow),
                  label: Text(_isTracking ? 'Detener' : 'Iniciar'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _isTracking ? Colors.red : Colors.green,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
            const Divider(),
            Text(
              '${_currentData?.stepCount ?? 0}',
              style: const TextStyle(
                fontSize: 64,
                fontWeight: FontWeight.bold,
                color: Color(0xFF6366F1),
              ),
            ),
            const Text('pasos', style: TextStyle(fontSize: 16, color: Colors.grey)),
            const SizedBox(height: 8),
            Text(
              'Magnitud: ${magnitude.toStringAsFixed(2)}',
              style: TextStyle(
                fontSize: 14,
                color: _isTracking ? Colors.grey.shade600 : Colors.transparent,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildInfoChip(
                  icon: _getActivityIcon(type),
                  label: _getActivityLabel(type),
                  color: _getActivityColor(type),
                ),
                _buildInfoChip(
                  icon: Icons.volume_up,
                  label: 'Voz activa',
                  color: Colors.green,
                ),
                _buildInfoChip(
                  icon: Icons.local_fire_department,
                  label: '${_currentData?.estimatedCalories.toStringAsFixed(1) ?? "0"} cal',
                  color: Colors.orange,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoChip({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 6),
          Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  IconData _getActivityIcon(ActivityType? type) {
    if (type == null) return Icons.help_outline;
    switch (type) {
      case ActivityType.walking:
        return Icons.directions_walk;
      case ActivityType.running:
        return Icons.directions_run;
      case ActivityType.stationary:
        return Icons.accessibility_new;
    }
  }

  String _getActivityLabel(ActivityType? type) {
    if (type == null) return 'Detectando...';
    switch (type) {
      case ActivityType.walking:
        return 'Caminando';
      case ActivityType.running:
        return 'Corriendo';
      case ActivityType.stationary:
        return 'Quieto';
    }
  }

  Color _getActivityColor(ActivityType? type) {
    if (type == null) return Colors.grey;
    switch (type) {
      case ActivityType.walking:
        return Colors.blue;
      case ActivityType.running:
        return Colors.green;
      case ActivityType.stationary:
        return Colors.grey;
    }
  }
}
