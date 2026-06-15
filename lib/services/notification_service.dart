import 'dart:math';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  bool get _isTest {
    if (kIsWeb) return false;
    try {
      return Platform.environment.containsKey('FLUTTER_TEST');
    } catch (_) {
      return false;
    }
  }

  final List<String> _quotes = [
    "Your bike is your best companion -Sun Tzu",
    "Get in my car? -Angry American Dude",
    "If your bike is your power, what are you without it? -Socrates",
    "A car is like a mother-in-law - if you let it, it will rule your life. -Jaime Lerner",
    "Two wheels move the soul. -Alexander The Great",
    "Happiness is a warm engine. -Some guy",
  ];

  NotificationResponse? _pendingResponse;
  Function(NotificationResponse)? _onActionReceived;

  set onActionReceived(Function(NotificationResponse)? callback) {
    _onActionReceived = callback;
    if (_pendingResponse != null && callback != null) {
      callback(_pendingResponse!);
      _pendingResponse = null;
    }
  }

  Function(NotificationResponse)? get onActionReceived => _onActionReceived;

  Future<void> init() async {
    if (_isTest) return;
    tz.initializeTimeZones();
    final timezoneInfo = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(timezoneInfo.identifier));

    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings initializationSettingsIOS =
        DarwinInitializationSettings(
          requestAlertPermission: true,
          requestBadgePermission: true,
          requestSoundPermission: true,
        );

    const InitializationSettings initializationSettings =
        InitializationSettings(
          android: initializationSettingsAndroid,
          iOS: initializationSettingsIOS,
        );

    await _notificationsPlugin.initialize(
      settings: initializationSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        if (_onActionReceived != null) {
          _onActionReceived!(response);
        } else {
          _pendingResponse = response;
        }
      },
    );

    final NotificationAppLaunchDetails? launchDetails =
        await _notificationsPlugin.getNotificationAppLaunchDetails();
    if (launchDetails != null && launchDetails.didNotificationLaunchApp) {
      final response = launchDetails.notificationResponse;
      if (response != null) {
        if (_onActionReceived != null) {
          _onActionReceived!(response);
        } else {
          _pendingResponse = response;
        }
      }
    }

    final androidImplementation = _notificationsPlugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    if (androidImplementation != null) {
      const AndroidNotificationChannel nudgeChannel =
          AndroidNotificationChannel(
            'eloto_nudge_channel',
            'Odometer Reminders',
            description: 'Reminders to log your current vehicle mileage.',
            importance: Importance.max,
            playSound: true,
            enableVibration: true,
          );

      await androidImplementation.createNotificationChannel(nudgeChannel);
    }
  }

  Future<void> requestPermissions() async {
    if (_isTest) return;
    final androidImplementation = _notificationsPlugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    if (androidImplementation != null) {
      await androidImplementation.requestNotificationsPermission();
      final bool? canScheduleExact = await androidImplementation
          .requestExactAlarmsPermission();
      if (canScheduleExact == false) {
        debugPrint(
          "ELOTO_WARN: Exact alarm permission denied. Routing user to settings.",
        );
      }
    }
  }

  Future<bool> checkNotificationPermission() async {
    if (_isTest) return true;
    try {
      if (Platform.isAndroid) {
        final androidImpl = _notificationsPlugin
            .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>();
        if (androidImpl != null) {
          return await androidImpl.areNotificationsEnabled() ?? false;
        }
      } else if (Platform.isIOS) {
        final iosImpl = _notificationsPlugin
            .resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin>();
        if (iosImpl != null) {
          final permissions = await iosImpl.checkPermissions();
          if (permissions != null) {
            return permissions.isEnabled;
          }
        }
      } else if (Platform.isMacOS) {
        final macosImpl = _notificationsPlugin
            .resolvePlatformSpecificImplementation<
                MacOSFlutterLocalNotificationsPlugin>();
        if (macosImpl != null) {
          final permissions = await macosImpl.checkPermissions();
          if (permissions != null) {
            return permissions.isEnabled;
          }
        }
      }
    } catch (e) {
      debugPrint("Error checking notification permissions: $e");
    }
    return false;
  }

  Future<void> scheduleOdometerNudge({
    required int hour,
    required int minute,
    required bool isDaily,
    int? dayOfWeek,
  }) async {
    if (_isTest) return;
    await requestPermissions();
    await cancelAll();

    final tz.TZDateTime now = tz.TZDateTime.now(tz.local);

    tz.TZDateTime scheduledDate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );

    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }

    if (!isDaily && dayOfWeek != null) {
      while (scheduledDate.weekday != dayOfWeek) {
        scheduledDate = scheduledDate.add(const Duration(days: 1));
      }
    }

    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
          'eloto_nudge_channel',
          'Odometer Reminders',
          channelDescription: 'Reminders to log your current vehicle mileage.',
          importance: Importance.max,
          priority: Priority.high,
        );

    final int uniqueId = Random().nextInt(100000);

    debugPrint(
      "ELOTO_TIME_DEBUG: now=${tz.TZDateTime.now(tz.local)} | scheduled=$scheduledDate | zone=${tz.local.name}",
    );
    await _notificationsPlugin.zonedSchedule(
      id: uniqueId,
      title: 'Update Your Vehicle Mileage',
      body: _quotes[Random().nextInt(_quotes.length)],
      scheduledDate: scheduledDate,
      notificationDetails: const NotificationDetails(
        android: androidPlatformChannelSpecifics,
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: isDaily
          ? DateTimeComponents.time
          : DateTimeComponents.dayOfWeekAndTime,
    );
  }

  Future<void> showInstantNotification() async {
    if (_isTest) return;
    await requestPermissions();

    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
          'eloto_instant_channel',
          'Instant Reminders',
          channelDescription: 'Instant test reminders.',
          importance: Importance.max,
          priority: Priority.high,
        );

    const NotificationDetails platformChannelSpecifics = NotificationDetails(
      android: androidPlatformChannelSpecifics,
    );

    final random = Random();
    final body = _quotes[random.nextInt(_quotes.length)];

    await _notificationsPlugin.show(
      id: 1,
      title: 'Update Your Vehicle Mileage',
      body: body,
      notificationDetails: platformChannelSpecifics,
    );
  }

  Future<void> cancelAll() async {
    if (_isTest) return;
    await _notificationsPlugin.cancelAll();
  }

  Future<void> scheduleAutoAddNotification({
    required int hour,
    required int minute,
    required String vehicleId,
    required String vehicleName,
    required double amount,
    required double currentOdometer,
  }) async {
    if (_isTest) return;
    await requestPermissions();

    final tz.TZDateTime now = tz.TZDateTime.now(tz.local);
    tz.TZDateTime scheduledDate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );

    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }

    final AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
          'eloto_auto_add_channel',
          'Automated Mileage Reminders',
          channelDescription: 'Notifications for automatically added mileage.',
          importance: Importance.max,
          priority: Priority.high,
          actions: [
            const AndroidNotificationAction(
              'undo_action',
              'Cancel',
              showsUserInterface: true,
            ),
          ],
        );

    final int uniqueId = vehicleId.hashCode;

    await _notificationsPlugin.zonedSchedule(
      id: uniqueId,
      title: 'Mileage Added Automatically',
      body: 'Added ${amount.toStringAsFixed(0)} km/mi to $vehicleName. Current odometer is ${currentOdometer.toStringAsFixed(0)} km/mi.',
      payload: 'undo_auto_add_$vehicleId',
      scheduledDate: scheduledDate,
      notificationDetails: NotificationDetails(
        android: androidPlatformChannelSpecifics,
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  Future<void> showMaintenanceNotification({
    required int id,
    required String title,
    required String body,
  }) async {
    if (_isTest) return;
    await requestPermissions();

    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
          'eloto_maintenance_channel',
          'Maintenance Reminders',
          channelDescription: 'Reminders for due or overdue vehicle maintenance.',
          importance: Importance.max,
          priority: Priority.high,
        );

    const NotificationDetails platformChannelSpecifics = NotificationDetails(
      android: androidPlatformChannelSpecifics,
    );

    await _notificationsPlugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: platformChannelSpecifics,
    );
  }
}
