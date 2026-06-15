import 'package:uuid/uuid.dart';

const _uuid = Uuid();

class OdometerLog {
  final DateTime date;
  final double mileage;
  // 'initialization', 'user_adjustment', 'auto_add', 'cancel_auto_add', 'maintenance_completed'
  final String type;
  final double changeAmount;
  final String? detail;

  OdometerLog({
    required this.date,
    required double mileage,
    this.type = 'user_adjustment',
    this.changeAmount = 0.0,
    this.detail,
  }) : mileage = mileage < 0.0 ? 0.0 : mileage;

  Map<String, dynamic> toJson() => {
    'date': date.toIso8601String(),
    'mileage': mileage,
    'type': type,
    'changeAmount': changeAmount,
    'detail': detail,
  };

  factory OdometerLog.fromJson(Map<String, dynamic> json) => OdometerLog(
    date: DateTime.parse(json['date'] as String),
    mileage: (json['mileage'] as num).toDouble(),
    type: json['type'] as String? ?? 'user_adjustment',
    changeAmount: (json['changeAmount'] as num?)?.toDouble() ?? 0.0,
    detail: json['detail'] as String?,
  );
}

class MaintenanceSchedule {
  final String id;
  final String title;
  final double? intervalMileage;
  final int? intervalMonths;
  final DateTime? lastCompletedDate;
  final double? lastCompletedMileage;

  MaintenanceSchedule({
    String? id,
    required this.title,
    this.intervalMileage,
    this.intervalMonths,
    this.lastCompletedDate,
    this.lastCompletedMileage,
  }) : id = id ?? _uuid.v4();

  MaintenanceSchedule copyWith({
    String? title,
    double? intervalMileage,
    int? intervalMonths,
    DateTime? lastCompletedDate,
    double? lastCompletedMileage,
  }) {
    return MaintenanceSchedule(
      id: id,
      title: title ?? this.title,
      intervalMileage: intervalMileage ?? this.intervalMileage,
      intervalMonths: intervalMonths ?? this.intervalMonths,
      lastCompletedDate: lastCompletedDate ?? this.lastCompletedDate,
      lastCompletedMileage: lastCompletedMileage ?? this.lastCompletedMileage,
    );
  }

  double getProgress(double currentMileage, DateTime currentDate) {
    double mileageProgress = 0.0;
    double timeProgress = 0.0;

    if (intervalMileage != null && intervalMileage! > 0) {
      final lastMileage = lastCompletedMileage ?? 0;
      final mileageDiff = currentMileage - lastMileage;
      mileageProgress = mileageDiff / intervalMileage!;
    }

    if (intervalMonths != null && intervalMonths! > 0) {
      final lastDate =
          lastCompletedDate ??
          DateTime.now().subtract(Duration(days: intervalMonths! * 30));
      final monthsDiff = currentDate.difference(lastDate).inDays / 30.0;
      timeProgress = monthsDiff / intervalMonths!;
    }

    return mileageProgress > timeProgress ? mileageProgress : timeProgress;
  }

  bool isDue(double currentMileage, DateTime currentDate) {
    return getProgress(currentMileage, currentDate) >= 1.0;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'intervalMileage': intervalMileage,
    'intervalMonths': intervalMonths,
    'lastCompletedDate': lastCompletedDate?.toIso8601String(),
    'lastCompletedMileage': lastCompletedMileage,
  };

  factory MaintenanceSchedule.fromJson(Map<String, dynamic> json) =>
      MaintenanceSchedule(
        id: json['id'] as String?,
        title: json['title'] as String,
        intervalMileage: (json['intervalMileage'] as num?)?.toDouble(),
        intervalMonths: json['intervalMonths'] as int?,
        lastCompletedDate: json['lastCompletedDate'] != null
            ? DateTime.parse(json['lastCompletedDate'] as String)
            : null,
        lastCompletedMileage: (json['lastCompletedMileage'] as num?)
            ?.toDouble(),
      );
}

class Vehicle {
  final String id;
  final String name;
  final String? description;
  final String? plateNumber;
  final String vehicleType;
  final double initialMileage;
  final double? dailyMileageEstimate;
  final List<OdometerLog> odometerLogs;
  final List<MaintenanceSchedule> schedules;

  Vehicle({
    String? id,
    required this.name,
    this.description,
    this.plateNumber,
    this.vehicleType = 'car',
    required double initialMileage,
    this.dailyMileageEstimate,
    List<OdometerLog>? odometerLogs,
    List<MaintenanceSchedule>? schedules,
  }) : id = id ?? _uuid.v4(),
       initialMileage = initialMileage < 0.0 ? 0.0 : initialMileage,
       schedules = schedules ?? [],
       odometerLogs = odometerLogs != null && odometerLogs.isNotEmpty
           ? odometerLogs
           : [
               OdometerLog(
                 date: DateTime.now(),
                 mileage: initialMileage < 0.0 ? 0.0 : initialMileage,
                 type: 'initialization',
                 changeAmount: initialMileage < 0.0 ? 0.0 : initialMileage,
               ),
             ];

  Vehicle copyWith({
    String? name,
    String? description,
    String? plateNumber,
    String? vehicleType,
    double? initialMileage,
    double? dailyMileageEstimate,
    List<OdometerLog>? odometerLogs,
    List<MaintenanceSchedule>? schedules,
  }) {
    return Vehicle(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      plateNumber: plateNumber ?? this.plateNumber,
      vehicleType: vehicleType ?? this.vehicleType,
      initialMileage: initialMileage ?? this.initialMileage,
      dailyMileageEstimate: dailyMileageEstimate ?? this.dailyMileageEstimate,
      odometerLogs: odometerLogs ?? this.odometerLogs,
      schedules: schedules ?? this.schedules,
    );
  }

  double get currentMileage {
    if (odometerLogs.isEmpty) return initialMileage;
    return odometerLogs.last.mileage;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'description': description,
    'plateNumber': plateNumber,
    'vehicleType': vehicleType,
    'initialMileage': initialMileage,
    'dailyMileageEstimate': dailyMileageEstimate,
    'odometerLogs': odometerLogs.map((log) => log.toJson()).toList(),
    'schedules': schedules.map((schedule) => schedule.toJson()).toList(),
  };

  factory Vehicle.fromJson(Map<String, dynamic> json) => Vehicle(
    id: json['id'] as String?,
    name: json['name'] as String,
    description: json['description'] as String?,
    plateNumber: json['plateNumber'] as String?,
    vehicleType: json['vehicleType'] as String? ?? 'car',
    initialMileage: (json['initialMileage'] as num).toDouble(),
    dailyMileageEstimate: (json['dailyMileageEstimate'] as num?)?.toDouble(),
    odometerLogs:
        (json['odometerLogs'] as List<dynamic>?)
            ?.map((e) => OdometerLog.fromJson(e as Map<String, dynamic>))
            .toList() ??
        [],
    schedules:
        (json['schedules'] as List<dynamic>?)
            ?.map(
              (e) => MaintenanceSchedule.fromJson(e as Map<String, dynamic>),
            )
            .toList() ??
        [],
  );
}
