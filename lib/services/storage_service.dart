import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';

class StorageService {
  static const String _fileName = 'vehicles.json';
  static const String _tmpFileName = 'vehicles.json.tmp';

  Future<File> get _localFile async {
    final directory = await getApplicationDocumentsDirectory();
    return File('${directory.path}/$_fileName');
  }

  Future<File> get _tmpLocalFile async {
    final directory = await getApplicationDocumentsDirectory();
    return File('${directory.path}/$_tmpFileName');
  }

  Future<List<Vehicle>> loadVehicles() async {
    try {
      final file = await _localFile;
      if (!await file.exists()) {
        return [];
      }

      final contents = await file.readAsString();
      final List<dynamic> jsonList = jsonDecode(contents);
      return jsonList
          .map((json) => Vehicle.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint("Error loading vehicles: $e");
      return [];
    }
  }

  Future<void> saveVehicles(List<Vehicle> vehicles) async {
    final tmpFile = await _tmpLocalFile;
    final file = await _localFile;

    final jsonList = vehicles.map((v) => v.toJson()).toList();
    final jsonString = jsonEncode(jsonList);

    await tmpFile.writeAsString(jsonString, flush: true);
    await tmpFile.rename(file.path);
  }

  Future<String> exportData() async {
    try {
      final vehicles = await loadVehicles();
      final prefs = await SharedPreferences.getInstance();

      final backupData = {
        'version': 1,
        'vehicles': vehicles.map((v) => v.toJson()).toList(),
        'settings': {
          'theme_preference': prefs.getString('theme_preference') ?? 'system',
          'nudge_enabled': prefs.getBool('nudge_enabled') ?? false,
          'nudge_hour': prefs.getInt('nudge_hour') ?? 18,
          'nudge_minute': prefs.getInt('nudge_minute') ?? 0,
          'nudge_is_daily': prefs.getBool('nudge_is_daily') ?? false,
          'nudge_day_of_week': prefs.getInt('nudge_day_of_week') ?? 1,
          'auto_add_hour': prefs.getInt('auto_add_hour') ?? 18,
          'auto_add_minute': prefs.getInt('auto_add_minute') ?? 0,
        },
      };

      final tempDir = await getTemporaryDirectory();
      final backupFile = File('${tempDir.path}/eloto_backup.json');
      await backupFile.writeAsString(jsonEncode(backupData), flush: true);
      return backupFile.path;
    } catch (e) {
      debugPrint("Error exporting data: $e");
      return "";
    }
  }

  Future<bool> importDataString(String contents) async {
    try {
      final decoded = jsonDecode(contents);
      List<Vehicle> vehicles = [];
      Map<String, dynamic>? settings;

      if (decoded is List) {
        vehicles = decoded
            .map((json) => Vehicle.fromJson(json as Map<String, dynamic>))
            .toList();
      } else if (decoded is Map<String, dynamic>) {
        if (decoded.containsKey('vehicles')) {
          final List<dynamic> jsonList = decoded['vehicles'];
          vehicles = jsonList
              .map((json) => Vehicle.fromJson(json as Map<String, dynamic>))
              .toList();
        }
        if (decoded.containsKey('settings')) {
          settings = decoded['settings'] as Map<String, dynamic>;
        }
      } else {
        return false;
      }

      await saveVehicles(vehicles);

      if (settings != null) {
        final prefs = await SharedPreferences.getInstance();
        if (settings.containsKey('theme_preference')) {
          await prefs.setString(
            'theme_preference',
            settings['theme_preference'],
          );
        }
        if (settings.containsKey('nudge_enabled')) {
          await prefs.setBool('nudge_enabled', settings['nudge_enabled']);
        }
        if (settings.containsKey('nudge_hour')) {
          await prefs.setInt('nudge_hour', settings['nudge_hour']);
        }
        if (settings.containsKey('nudge_minute')) {
          await prefs.setInt('nudge_minute', settings['nudge_minute']);
        }
        if (settings.containsKey('nudge_is_daily')) {
          await prefs.setBool('nudge_is_daily', settings['nudge_is_daily']);
        }
        if (settings.containsKey('nudge_day_of_week')) {
          await prefs.setInt(
            'nudge_day_of_week',
            settings['nudge_day_of_week'],
          );
        }
        if (settings.containsKey('auto_add_hour')) {
          await prefs.setInt('auto_add_hour', settings['auto_add_hour']);
        }
        if (settings.containsKey('auto_add_minute')) {
          await prefs.setInt('auto_add_minute', settings['auto_add_minute']);
        }
      }

      return true;
    } catch (e) {
      debugPrint("Error importing data: $e");
      return false;
    }
  }
}
