import 'dart:async';
import 'dart:math';
import 'package:sensors_plus/sensors_plus.dart';
import '../domain/activity_state.dart';

typedef ActivityCallback = void Function(ActivitySnapshot snapshot);
typedef FallCallback = void Function();

class ActivityService {
  StreamSubscription<AccelerometerEvent>? _subscription;
  bool _running = false;

  final List<double> _magnitudeWindow = [];
  static const int _smoothingWindow = 3;

  ActivityType _currentRawType = ActivityType.stationary;
  ActivityType? _lastAnnouncedType;
  DateTime? _stateStartTime;

  static const _debounceDuration = Duration(seconds: 2);

  double stillThreshold = 9.9;
  double walkingThreshold = 10.2;
  double runningThreshold = 13.0;

  double lastMagnitude = 0.0;

  bool _possibleFall = false;
  DateTime? _fallImpactTime;
  DateTime? _fallCooldownUntil;
  static const _fallImpactThreshold = 25.0;
  static const _fallStillThreshold = 10.0;
  static const _fallVerificationWindow = Duration(seconds: 2);
  static const _fallCooldown = Duration(seconds: 30);

  ActivityCallback? onActivityChanged;
  FallCallback? onFallDetected;

  bool get isRunning => _running;

  Future<void> start() async {
    if (_running) return;
    _subscription = accelerometerEventStream(
      samplingPeriod: SensorInterval.uiInterval,
    ).listen(
      _onSensorEvent,
      onError: (_) {},
      cancelOnError: false,
    );
    _running = true;
  }

  void _onSensorEvent(AccelerometerEvent event) {
    final magnitude = sqrt(event.x * event.x + event.y * event.y + event.z * event.z);
    lastMagnitude = magnitude;

    _magnitudeWindow.add(magnitude);
    if (_magnitudeWindow.length > _smoothingWindow) {
      _magnitudeWindow.removeAt(0);
    }

    final avgMagnitude = _magnitudeWindow.isEmpty
        ? magnitude
        : _magnitudeWindow.reduce((a, b) => a + b) / _magnitudeWindow.length;

    final peakMagnitude = _magnitudeWindow.isEmpty
        ? magnitude
        : _magnitudeWindow.reduce((a, b) => a > b ? a : b);

    if (_tryDetectFall(avgMagnitude)) return;

    final now = DateTime.now();
    final rawType = _classifyActivity(peakMagnitude);

    if (rawType != _currentRawType) {
      _currentRawType = rawType;
      _stateStartTime = now;
    } else {
      if (_stateStartTime == null) {
        _stateStartTime = now;
      } else if (_lastAnnouncedType != rawType) {
        if (now.difference(_stateStartTime!) >= _debounceDuration) {
          _lastAnnouncedType = rawType;
          onActivityChanged?.call(ActivitySnapshot(
            type: rawType,
            magnitude: peakMagnitude,
            timestamp: now,
          ));
        }
      }
    }
  }

  ActivityType _classifyActivity(double magnitude) {
    if (magnitude >= runningThreshold) {
      return ActivityType.running;
    }
    if (magnitude >= walkingThreshold && magnitude < 11.0) {
      return ActivityType.walking;
    }
    if (magnitude < stillThreshold) {
      return ActivityType.stationary;
    }
    // Cualquier valor entre 9.9 y 10.2, o entre 11.0 y 13.0 → Caminando
    return ActivityType.walking;
  }

  bool _tryDetectFall(double magnitude) {
    if (_fallCooldownUntil != null && DateTime.now().isBefore(_fallCooldownUntil!)) {
      return false;
    }

    if (!_possibleFall && magnitude > _fallImpactThreshold) {
      _possibleFall = true;
      _fallImpactTime = DateTime.now();
      return true;
    }

    if (_possibleFall) {
      final elapsed = DateTime.now().difference(_fallImpactTime!);

      if (elapsed > _fallVerificationWindow) {
        _possibleFall = false;
        return false;
      }

      if (magnitude < _fallStillThreshold) {
        _possibleFall = false;
        _lastAnnouncedType = ActivityType.fallen;
        _fallCooldownUntil = DateTime.now().add(_fallCooldown);
        _currentRawType = ActivityType.stationary;
        _stateStartTime = null;
        onFallDetected?.call();
        return true;
      }
    }

    return false;
  }

  void stop() {
    _running = false;
    _subscription?.cancel();
    _subscription = null;
  }
}
