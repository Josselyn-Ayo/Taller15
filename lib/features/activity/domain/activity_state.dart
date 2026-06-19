enum ActivityType {
  stationary,
  walking,
  running,
  fallen,
}

extension ActivityTypeX on ActivityType {
  String get label {
    switch (this) {
      case ActivityType.stationary:
        return 'Quieto';
      case ActivityType.walking:
        return 'Caminando';
      case ActivityType.running:
        return 'Corriendo';
      case ActivityType.fallen:
        return 'Caída detectada';
    }
  }

  String get announcement {
    switch (this) {
      case ActivityType.stationary:
        return 'Te has detenido';
      case ActivityType.walking:
        return 'Estás caminando';
      case ActivityType.running:
        return 'Estás corriendo';
      case ActivityType.fallen:
        return 'Se ha detectado una caída';
    }
  }
}

class ActivitySnapshot {
  final ActivityType type;
  final double magnitude;
  final DateTime timestamp;

  const ActivitySnapshot({
    required this.type,
    required this.magnitude,
    required this.timestamp,
  });
}
