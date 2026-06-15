import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';
import '../models/models.dart';
import 'notification_service.dart';

class AutomatedMileageHelper {
  static Future<List<Vehicle>> syncAutomatedMileage({
    required List<Vehicle> vehicles,
    required NotificationService notificationService,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final lastAutoAddStr = prefs.getString('last_auto_add_date');
    final autoAddHour = prefs.getInt('auto_add_hour') ?? 18;
    final autoAddMinute = prefs.getInt('auto_add_minute') ?? 0;

    final now = DateTime.now();
    final todayMidnight = DateTime(now.year, now.month, now.day);

    final todayTriggerTime = DateTime(
      now.year,
      now.month,
      now.day,
      autoAddHour,
      autoAddMinute,
    );

    final String todaySyncKey =
        "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";

    debugPrint(
      'ELOTO_SYNC: now=$now lastAutoAdd=$lastAutoAddStr todaySyncKey=$todaySyncKey triggerTime=$todayTriggerTime',
    );

    List<Vehicle> updatedVehicles = List.from(vehicles);

    if (lastAutoAddStr != todaySyncKey) {
      DateTime lastSyncDate;
      if (lastAutoAddStr != null) {
        lastSyncDate = DateTime.parse(lastAutoAddStr);
      } else {
        lastSyncDate = todayMidnight.subtract(const Duration(days: 1));
      }

      lastSyncDate = DateTime(
        lastSyncDate.year,
        lastSyncDate.month,
        lastSyncDate.day,
      );

      DateTime checkDate = lastSyncDate.add(const Duration(days: 1));

      while (checkDate.isBefore(todayMidnight) ||
          checkDate.isAtSameMomentAs(todayMidnight)) {
        final triggerTime = DateTime(
          checkDate.year,
          checkDate.month,
          checkDate.day,
          autoAddHour,
          autoAddMinute,
        );

        if (triggerTime.isAfter(now)) {
          debugPrint(
            'ELOTO_SYNC: triggerTime $triggerTime is after now, breaking',
          );
          break;
        }

        for (int i = 0; i < updatedVehicles.length; i++) {
          final vehicle = updatedVehicles[i];

          final bool logAlreadyExists = vehicle.odometerLogs.any(
            (log) =>
                log.type == 'auto_add' &&
                log.date.year == checkDate.year &&
                log.date.month == checkDate.month &&
                log.date.day == checkDate.day,
          );

          if (logAlreadyExists) {
            debugPrint(
              'ELOTO_SYNC: Log already exists for ${vehicle.name} on $checkDate',
            );
            continue;
          }

          if (vehicle.dailyMileageEstimate != null &&
              vehicle.dailyMileageEstimate! > 0) {
            final newMileage =
                vehicle.currentMileage + vehicle.dailyMileageEstimate!;

            final log = OdometerLog(
              date: triggerTime,
              mileage: double.parse(newMileage.toStringAsFixed(1)),
              type: 'auto_add',
              changeAmount: vehicle.dailyMileageEstimate!,
            );

            updatedVehicles[i] = vehicle.copyWith(
              odometerLogs: [...vehicle.odometerLogs, log],
            );
            debugPrint(
              'ELOTO_SYNC: Added ${vehicle.dailyMileageEstimate} to ${vehicle.name}, new mileage=$newMileage',
            );
          }
        }

        lastSyncDate = checkDate;
        checkDate = checkDate.add(const Duration(days: 1));
      }

      if (now.isAfter(todayTriggerTime) ||
          now.isAtSameMomentAs(todayTriggerTime)) {
        await prefs.setString('last_auto_add_date', todaySyncKey);
      } else {
        final previousDay = todayMidnight.subtract(const Duration(days: 1));
        await prefs.setString(
          'last_auto_add_date',
          "${previousDay.year}-${previousDay.month.toString().padLeft(2, '0')}-${previousDay.day.toString().padLeft(2, '0')}",
        );
      }
    } else {
      debugPrint('ELOTO_SYNC: Already synced today, skipping');
    }

    await scheduleAutoAddNotifications(
      vehicles: updatedVehicles,
      notificationService: notificationService,
      hour: autoAddHour,
      minute: autoAddMinute,
    );

    return updatedVehicles;
  }

  static Future<void> scheduleAutoAddNotifications({
    required List<Vehicle> vehicles,
    required NotificationService notificationService,
    required int hour,
    required int minute,
  }) async {
    for (var vehicle in vehicles) {
      if (vehicle.dailyMileageEstimate != null &&
          vehicle.dailyMileageEstimate! > 0) {
        final currentOdo =
            vehicle.currentMileage + vehicle.dailyMileageEstimate!;
        await notificationService.scheduleAutoAddNotification(
          hour: hour,
          minute: minute,
          vehicleId: vehicle.id,
          vehicleName: vehicle.name,
          amount: vehicle.dailyMileageEstimate!,
          currentOdometer: currentOdo,
        );
      }
    }
  }

  static Vehicle? undoAutoAdd({
    required Vehicle vehicle,
  }) {
    OdometerLog? targetLog;
    for (int i = vehicle.odometerLogs.length - 1; i >= 0; i--) {
      if (vehicle.odometerLogs[i].type == 'auto_add') {
        targetLog = vehicle.odometerLogs[i];
        break;
      }
    }

    if (targetLog == null) {
      debugPrint('ELOTO_UNDO: No auto_add log found for ${vehicle.name}');
      return null;
    }

    final bool alreadyCancelled = vehicle.odometerLogs.any(
      (log) =>
          log.type == 'cancel_auto_add' &&
          log.date.year == targetLog!.date.year &&
          log.date.month == targetLog.date.month &&
          log.date.day == targetLog.date.day,
    );

    if (alreadyCancelled) {
      debugPrint(
        'ELOTO_UNDO: Already cancelled auto_add for ${vehicle.name} on ${targetLog.date}',
      );
      return null;
    }

    final cancelLog = OdometerLog(
      date: DateTime.now(),
      mileage: double.parse(
        (vehicle.currentMileage - targetLog.changeAmount).toStringAsFixed(1),
      ),
      type: 'cancel_auto_add',
      changeAmount: -targetLog.changeAmount,
    );

    debugPrint(
      'ELOTO_UNDO: Cancelled auto_add of ${targetLog.changeAmount} for ${vehicle.name}',
    );

    return vehicle.copyWith(
      odometerLogs: [...vehicle.odometerLogs, cancelLog],
    );
  }
}
