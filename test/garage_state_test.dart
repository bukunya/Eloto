import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:eloto/state/garage_state.dart';
import 'package:eloto/models/models.dart';
import 'package:eloto/services/notification_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUpAll(() {
    tempDir = Directory.systemTemp.createTempSync();

    const MethodChannel(
      'plugins.flutter.io/path_provider_android',
    ).setMockMethodCallHandler((MethodCall methodCall) async {
      if (methodCall.method == 'getApplicationDocumentsDirectory') {
        return tempDir.path;
      }
      return null;
    });
    const MethodChannel(
      'plugins.flutter.io/path_provider',
    ).setMockMethodCallHandler((MethodCall methodCall) async {
      if (methodCall.method == 'getApplicationDocumentsDirectory') {
        return tempDir.path;
      }
      return null;
    });
  });

  tearDownAll(() {
    try {
      tempDir.deleteSync(recursive: true);
    } catch (_) {}
  });

  group('GarageState Automated Mileage', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
    });

    test(
      'syncAutomatedMileage adds mileage if trigger time has passed',
      () async {
        final state = GarageState();
        await state.reloadFromDisk();

        final vehicle = Vehicle(
          name: 'Test Car',
          initialMileage: 100.0,
          dailyMileageEstimate: 10.0,
        );
        state.addVehicle(vehicle);

        final prefs = await SharedPreferences.getInstance();
        final yesterday = DateTime.now().subtract(const Duration(days: 1));
        await prefs.setString(
          'last_auto_add_date',
          "${yesterday.year}-${yesterday.month.toString().padLeft(2, '0')}-${yesterday.day.toString().padLeft(2, '0')}",
        );
        await prefs.setInt('auto_add_hour', 18);
        await prefs.setInt('auto_add_minute', 0);

        await state.syncAutomatedMileage();

        final updatedVehicle = state.vehicles.first;

        final now = DateTime.now();
        final todayTrigger = DateTime(now.year, now.month, now.day, 18, 0);
        if (now.isAfter(todayTrigger)) {
          expect(updatedVehicle.currentMileage, 110.0);
          expect(updatedVehicle.odometerLogs.length, 2);
          expect(updatedVehicle.odometerLogs[0].type, 'initialization');
          expect(updatedVehicle.odometerLogs[1].type, 'auto_add');
          expect(updatedVehicle.odometerLogs[1].changeAmount, 10.0);
        } else {
          expect(updatedVehicle.currentMileage, 100.0);
          expect(updatedVehicle.odometerLogs.length, 1);
          expect(updatedVehicle.odometerLogs[0].type, 'initialization');
        }
      },
    );

    test(
      'undoAutoAdd appends cancellation log and decreases mileage',
      () async {
        final state = GarageState();
        await state.reloadFromDisk();

        final vehicle = Vehicle(
          name: 'Test Car',
          initialMileage: 100.0,
          dailyMileageEstimate: 10.0,
        );
        state.addVehicle(vehicle);

        await Future.delayed(const Duration(milliseconds: 50));

        state.addOdometerLog(vehicle.id, 150.0);

        final vehicleAfterManualLog = state.vehicles.firstWhere(
          (v) => v.id == vehicle.id,
        );

        final autoAddLog = OdometerLog(
          date: DateTime.now(),
          mileage: vehicleAfterManualLog.currentMileage + 10.0,
          type: 'auto_add',
          changeAmount: 10.0,
        );
        state.updateVehicle(
          vehicleAfterManualLog.copyWith(
            odometerLogs: [...vehicleAfterManualLog.odometerLogs, autoAddLog],
          ),
        );

        final vehicleAfterAutoLog = state.vehicles.firstWhere(
          (v) => v.id == vehicle.id,
        );

        expect(vehicleAfterAutoLog.currentMileage, 160.0);
        expect(vehicleAfterAutoLog.odometerLogs.last.type, 'auto_add');

        final notificationService = NotificationService();
        notificationService.onActionReceived?.call(
          NotificationResponse(
            id: 0,
            actionId: 'undo_action',
            payload: 'undo_auto_add_${vehicle.id}',
            notificationResponseType:
                NotificationResponseType.selectedNotificationAction,
          ),
        );

        await Future.delayed(const Duration(milliseconds: 100));

        final finalVehicle = state.vehicles.firstWhere(
          (v) => v.id == vehicle.id,
        );
        expect(finalVehicle.currentMileage, 150.0);
        expect(finalVehicle.odometerLogs.last.type, 'cancel_auto_add');
        expect(finalVehicle.odometerLogs.last.changeAmount, -10.0);
      },
    );
  });
}
