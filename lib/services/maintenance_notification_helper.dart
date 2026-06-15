import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';
import 'notification_service.dart';

class MaintenanceNotificationHelper {
  static Future<void> checkMaintenanceNotifications({
    required List<Vehicle> vehicles,
    required NotificationService notificationService,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();

    for (final vehicle in vehicles) {
      for (final schedule in vehicle.schedules) {
        double? remainingMileage;
        int? remainingDays;

        if (schedule.intervalMileage != null && schedule.intervalMileage! > 0) {
          final lastMileage = schedule.lastCompletedMileage ?? 0;
          final mileageDiff = vehicle.currentMileage - lastMileage;
          remainingMileage = schedule.intervalMileage! - mileageDiff;
        }

        if (schedule.intervalMonths != null && schedule.intervalMonths! > 0) {
          final lastDate = schedule.lastCompletedDate ??
              (vehicle.odometerLogs.isNotEmpty
                  ? vehicle.odometerLogs.first.date
                  : now);
          final dueDate = DateTime(
            lastDate.year,
            lastDate.month + schedule.intervalMonths!,
            lastDate.day,
          );
          remainingDays = dueDate.difference(now).inDays;
        }

        final isOverdue = (remainingMileage != null && remainingMileage <= 0) ||
            (remainingDays != null && remainingDays <= 0);

        final String overdueStartDateKey = 'm_schedule_${schedule.id}_overdue_start_date';
        final String lastNotifiedDayKey = 'm_schedule_${schedule.id}_last_notified_day';
        final String notifiedMileageMilestoneKey = 'm_schedule_${schedule.id}_notified_mileage_milestone';
        final String lastNotifiedDaysMilestoneKey = 'm_schedule_${schedule.id}_last_notified_days_milestone';

        final todayStr = "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
        final String? lastNotifiedDay = prefs.getString(lastNotifiedDayKey);

        if (isOverdue) {
          String? overdueStartDateStr = prefs.getString(overdueStartDateKey);
          DateTime overdueStartDate;
          if (overdueStartDateStr == null) {
            overdueStartDate = now;
            await prefs.setString(overdueStartDateKey, todayStr);
          } else {
            overdueStartDate = DateTime.parse(overdueStartDateStr);
          }

          final daysOverdue = now.difference(overdueStartDate).inDays;

          bool shouldNotify = false;
          if (lastNotifiedDay != todayStr) {
            if (daysOverdue <= 3) {
              shouldNotify = true;
            } else {
              final daysSinceThree = daysOverdue - 3;
              if (daysSinceThree % 7 == 0) {
                shouldNotify = true;
              }
            }
          }

          if (shouldNotify) {
            final notificationId = schedule.id.hashCode;
            String body;
            if (daysOverdue == 0) {
              body = "Maintenance for ${vehicle.name} (${schedule.title}) is due today!";
            } else {
              body =
                  "Maintenance for ${vehicle.name} (${schedule.title}) has been overdue for $daysOverdue day(s).";
            }

            await notificationService.showMaintenanceNotification(
              id: notificationId,
              title: "Maintenance Overdue",
              body: body,
            );
            await prefs.setString(lastNotifiedDayKey, todayStr);
          }
        } else {
          if (remainingMileage != null &&
              remainingMileage > 0 &&
              remainingMileage <= 50) {
            final bool alreadyNotifiedMileage =
                prefs.getBool(notifiedMileageMilestoneKey) ?? false;
            if (!alreadyNotifiedMileage && lastNotifiedDay != todayStr) {
              final notificationId = schedule.id.hashCode;
              await notificationService.showMaintenanceNotification(
                id: notificationId,
                title: "Maintenance Approaching",
                body:
                    "Maintenance for ${vehicle.name} (${schedule.title}) is due in ${remainingMileage.toStringAsFixed(0)} km/mi.",
              );
              await prefs.setBool(notifiedMileageMilestoneKey, true);
              await prefs.setString(lastNotifiedDayKey, todayStr);
            }
          }

          if (remainingDays != null &&
              remainingDays > 0 &&
              remainingDays <= 7) {
            int milestone = 7;
            if (remainingDays <= 1) {
              milestone = 1;
            } else if (remainingDays <= 3) {
              milestone = 3;
            }

            final int lastNotifiedMilestone =
                prefs.getInt(lastNotifiedDaysMilestoneKey) ?? 99;
            if (milestone < lastNotifiedMilestone &&
                lastNotifiedDay != todayStr) {
              final notificationId = schedule.id.hashCode;
              await notificationService.showMaintenanceNotification(
                id: notificationId,
                title: "Maintenance Approaching",
                body:
                    "Maintenance for ${vehicle.name} (${schedule.title}) is due in $remainingDays day(s).",
              );
              await prefs.setInt(lastNotifiedDaysMilestoneKey, milestone);
              await prefs.setString(lastNotifiedDayKey, todayStr);
            }
          }

          await prefs.remove(overdueStartDateKey);
        }
      }
    }
  }

  static Future<void> clearMaintenanceNotificationFlags(String scheduleId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('m_schedule_${scheduleId}_overdue_start_date');
    await prefs.remove('m_schedule_${scheduleId}_last_notified_day');
    await prefs.remove('m_schedule_${scheduleId}_notified_mileage_milestone');
    await prefs.remove('m_schedule_${scheduleId}_last_notified_days_milestone');
  }
}
