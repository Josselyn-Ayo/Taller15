import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../../../core/platform/platform_channels.dart';
import '../../domain/entities/step_data.dart';

abstract class AccelerometerDataSource {
  Stream<StepData> get stepStream;
  Future<void> startCounting();
  Future<void> stopCounting();
  Future<bool> requestPermissions();
}

class AccelerometerDataSourceImpl implements AccelerometerDataSource {
  final EventChannel _eventChannel = const EventChannel(
    PlatformChannels.accelerometer
  );

  final MethodChannel _methodChannel = const MethodChannel(
    '${PlatformChannels.accelerometer}/control'
  );

  @override
  Stream<StepData> get stepStream {
    return _eventChannel.receiveBroadcastStream().map((event) {
      return StepData.fromMap(event as Map<dynamic, dynamic>);
    });
  }

  @override
  Future<void> startCounting() async {
    await _methodChannel.invokeMethod('start');
  }

  @override
  Future<void> stopCounting() async {
    await _methodChannel.invokeMethod('stop');
  }

  @override
  Future<bool> requestPermissions() async {
    try {
      final activityStatus = await Permission.activityRecognition.request();
      if (activityStatus.isDenied || activityStatus.isPermanentlyDenied) {
        return false;
      }
      final sensorsStatus = await Permission.sensors.request();
      if (sensorsStatus.isDenied || sensorsStatus.isPermanentlyDenied) {
        return false;
      }
      return true;
    } catch (_) {
      return true;
    }
  }
}
