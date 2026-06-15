import 'package:flutter_test/flutter_test.dart';
import 'package:eloto/models/models.dart';

void main() {
  group('MaintenanceSchedule', () {
    test('getProgress calculates correctly for mileage', () {
      final schedule = MaintenanceSchedule(
        title: 'Oil Change',
        intervalMileage: 5000,
        lastCompletedMileage: 10000,
      );

      expect(schedule.getProgress(12500, DateTime.now()), 0.5);

      expect(schedule.getProgress(15000, DateTime.now()), 1.0);
      expect(schedule.isDue(15000, DateTime.now()), true);
    });

    test('getProgress calculates correctly for time', () {
      final lastMonth = DateTime.now().subtract(const Duration(days: 30));

      final schedule = MaintenanceSchedule(
        title: 'Inspection',
        intervalMonths: 6,
        lastCompletedDate: lastMonth,
      );

      final progress = schedule.getProgress(0, DateTime.now());
      expect(progress, closeTo(1 / 6, 0.05));
      expect(schedule.isDue(0, DateTime.now()), false);
    });

    test('getProgress takes the highest progress of both triggers', () {
      final lastMonth = DateTime.now().subtract(const Duration(days: 30));

      final schedule = MaintenanceSchedule(
        title: 'Tire Rotation',
        intervalMileage: 10000,
        intervalMonths: 12,
        lastCompletedDate: lastMonth,
        lastCompletedMileage: 10000,
      );

      final progress = schedule.getProgress(19000, DateTime.now());

      expect(progress, 0.9);
    });
  });

  group('Serialization', () {
    test('Vehicle serialization to/from JSON', () {
      final original = Vehicle(
        name: 'Honda Civic',
        description: 'My daily driver',
        initialMileage: 15000,
        odometerLogs: [OdometerLog(date: DateTime(2023, 1, 1), mileage: 15500)],
        schedules: [
          MaintenanceSchedule(title: 'Oil Change', intervalMileage: 5000),
        ],
      );

      final jsonMap = original.toJson();
      final restored = Vehicle.fromJson(jsonMap);

      expect(restored.id, original.id);
      expect(restored.name, original.name);
      expect(restored.initialMileage, original.initialMileage);
      expect(restored.odometerLogs.length, 1);
      expect(restored.schedules.length, 1);
      expect(restored.odometerLogs.first.mileage, 15500);
      expect(restored.schedules.first.title, 'Oil Change');
    });
  });

  group('Mileage Floor Clamping', () {
    test('OdometerLog clamps negative mileage to 0.0', () {
      final log = OdometerLog(
        date: DateTime.now(),
        mileage: -100.0,
      );
      expect(log.mileage, 0.0);
    });

    test('Vehicle clamps negative initialMileage to 0.0', () {
      final vehicle = Vehicle(
        name: 'Negative Test Car',
        initialMileage: -500.0,
      );
      expect(vehicle.initialMileage, 0.0);
      expect(vehicle.odometerLogs.first.mileage, 0.0);
    });
  });
}
