import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';
import '../services/storage_service.dart';
import '../services/notification_service.dart';
import '../services/automated_mileage_helper.dart';
import '../services/maintenance_notification_helper.dart';
import '../theme/theme_notifier.dart';

class GarageState extends ChangeNotifier {
  final StorageService _storageService = StorageService();
  final NotificationService _notificationService = NotificationService();
  List<Vehicle> _vehicles = [];
  bool _isLoading = true;
  Future<void> _saveQueue = Future.value();
  List<Vehicle> get vehicles => _vehicles;
  bool get isLoading => _isLoading;
  Timer? _liveClockTimer;

  GarageState() {
    _init();
  }

  Future<void> _init() async {
    _vehicles = await _storageService.loadVehicles();

    _notificationService.onActionReceived = (response) async {
      final payload = response.payload;
      final actionId = response.actionId;
      debugPrint('ELOTO_NOTIF: Received action=$actionId payload=$payload');
      if (actionId == 'undo_action' &&
          payload != null &&
          payload.startsWith('undo_auto_add_')) {
        final vehicleId = payload.substring('undo_auto_add_'.length);
        await undoAutoAdd(vehicleId);
      }
    };

    await syncAutomatedMileage();
    _isLoading = false;
    notifyListeners();

    _startLiveClockMonitor();
  }

  Future<void> syncAutomatedMileage() async {
    _vehicles = await AutomatedMileageHelper.syncAutomatedMileage(
      vehicles: _vehicles,
      notificationService: _notificationService,
    );
    await _save();
    await checkMaintenanceNotifications();
  }

  Future<void> undoAutoAdd(String vehicleId) async {
    final index = _vehicles.indexWhere((v) => v.id == vehicleId);
    if (index == -1) return;

    final updated = AutomatedMileageHelper.undoAutoAdd(vehicle: _vehicles[index]);
    if (updated != null) {
      _vehicles[index] = updated;
      await _save();
    }
  }

  Future<void> _save() async {
    _saveQueue = _saveQueue
        .then((_) async {
          await _storageService.saveVehicles(_vehicles);
          notifyListeners();
        })
        .catchError((e) {
          debugPrint("Error saving vehicles: $e");
        });
    await _saveQueue;
  }

  void addVehicle(Vehicle vehicle) {
    _vehicles.add(vehicle);
    _save();
    syncAutomatedMileage();
  }

  void updateVehicle(Vehicle updatedVehicle) {
    final index = _vehicles.indexWhere((v) => v.id == updatedVehicle.id);
    if (index != -1) {
      _vehicles[index] = updatedVehicle;
      _save();
      syncAutomatedMileage();
    }
  }

  void deleteVehicle(String id) {
    _vehicles.removeWhere((v) => v.id == id);
    _save();
  }

  void addOdometerLog(String vehicleId, double mileage) {
    final vehicle = _vehicles.firstWhere((v) => v.id == vehicleId);
    final change = mileage - vehicle.currentMileage;
    final log = OdometerLog(
      date: DateTime.now(),
      mileage: mileage,
      type: 'user_adjustment',
      changeAmount: change,
    );
    final updatedVehicle = vehicle.copyWith(
      odometerLogs: [...vehicle.odometerLogs, log],
    );
    updateVehicle(updatedVehicle);
  }

  void addMaintenanceSchedule(String vehicleId, MaintenanceSchedule schedule) {
    final vehicle = _vehicles.firstWhere((v) => v.id == vehicleId);
    final updatedVehicle = vehicle.copyWith(
      schedules: [...vehicle.schedules, schedule],
    );
    updateVehicle(updatedVehicle);
  }

  Future<void> completeMaintenance(
    String vehicleId,
    String scheduleId,
    double currentMileage,
  ) async {
    final vehicle = _vehicles.firstWhere((v) => v.id == vehicleId);
    final scheduleIndex = vehicle.schedules.indexWhere(
      (s) => s.id == scheduleId,
    );
    if (scheduleIndex != -1) {
      final schedule = vehicle.schedules[scheduleIndex];
      final updatedSchedule = schedule.copyWith(
        lastCompletedDate: DateTime.now(),
        lastCompletedMileage: currentMileage,
      );

      final updatedSchedules = List<MaintenanceSchedule>.from(
        vehicle.schedules,
      );
      updatedSchedules[scheduleIndex] = updatedSchedule;

      final newLog = OdometerLog(
        date: DateTime.now(),
        mileage: currentMileage,
        type: 'maintenance_completed',
        changeAmount: 0.0,
        detail: schedule.title,
      );

      final updatedLogs = [...vehicle.odometerLogs, newLog];

      await MaintenanceNotificationHelper.clearMaintenanceNotificationFlags(scheduleId);

      updateVehicle(
        vehicle.copyWith(
          schedules: updatedSchedules,
          odometerLogs: updatedLogs,
        ),
      );
    }
  }

  void _startLiveClockMonitor() {
    _liveClockTimer?.cancel();
    _liveClockTimer = Timer.periodic(const Duration(seconds: 15), (_) async {
      final prefs = await SharedPreferences.getInstance();
      final lastAutoAddStr = prefs.getString('last_auto_add_date');
      final now = DateTime.now();
      final todaySyncKey =
          "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";

      if (lastAutoAddStr != todaySyncKey) {
        final autoAddHour = prefs.getInt('auto_add_hour') ?? 18;
        final autoAddMinute = prefs.getInt('auto_add_minute') ?? 0;
        final triggerTime = DateTime(
          now.year,
          now.month,
          now.day,
          autoAddHour,
          autoAddMinute,
        );

        if (now.isAfter(triggerTime) || now.isAtSameMomentAs(triggerTime)) {
          await syncAutomatedMileage();
        }
      }
    });
  }

  Future<void> reloadFromDisk() async {
    _isLoading = true;
    notifyListeners();
    _vehicles = await _storageService.loadVehicles();

    await themeNotifier.reloadTheme();

    final prefs = await SharedPreferences.getInstance();
    final nudgeEnabled = prefs.getBool('nudge_enabled') ?? false;
    if (nudgeEnabled) {
      final hour = prefs.getInt('nudge_hour') ?? 18;
      final minute = prefs.getInt('nudge_minute') ?? 0;
      final isDaily = prefs.getBool('nudge_is_daily') ?? false;
      final dayOfWeek = prefs.getInt('nudge_day_of_week') ?? 1;
      await _notificationService.scheduleOdometerNudge(
        hour: hour,
        minute: minute,
        isDaily: isDaily,
        dayOfWeek: dayOfWeek,
      );
    } else {
      await _notificationService.cancelAll();
    }

    await syncAutomatedMileage();
    _isLoading = false;
    notifyListeners();
  }

  Future<void> checkMaintenanceNotifications() async {
    await MaintenanceNotificationHelper.checkMaintenanceNotifications(
      vehicles: _vehicles,
      notificationService: _notificationService,
    );
  }

  StorageService get storage => _storageService;

  @override
  void dispose() {
    _liveClockTimer?.cancel();
    super.dispose();
  }
}
