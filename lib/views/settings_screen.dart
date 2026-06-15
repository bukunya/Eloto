import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/notification_service.dart';
import '../state/garage_state.dart';
import '../theme/theme_notifier.dart';
import 'widgets.dart';
import 'maintenance_screen.dart';

class SettingsScreen extends StatefulWidget {
  final GarageState state;

  const SettingsScreen({super.key, required this.state});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final NotificationService _notificationService = NotificationService();
  bool _nudgeEnabled = false;
  TimeOfDay _nudgeTime = const TimeOfDay(hour: 18, minute: 0);
  bool _isDaily = false;
  int _dayOfWeek = 1;
  TimeOfDay _autoAddTime = const TimeOfDay(hour: 18, minute: 0);
  bool _isLoadingPrefs = true;
  bool _notificationsAllowed = false;

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    final allowed = await _notificationService.checkNotificationPermission();
    setState(() {
      _nudgeEnabled = prefs.getBool('nudge_enabled') ?? false;
      final hour = prefs.getInt('nudge_hour') ?? 18;
      final minute = prefs.getInt('nudge_minute') ?? 0;
      _nudgeTime = TimeOfDay(hour: hour, minute: minute);
      _isDaily = prefs.getBool('nudge_is_daily') ?? false;
      _dayOfWeek = prefs.getInt('nudge_day_of_week') ?? 1;

      final autoAddHour = prefs.getInt('auto_add_hour') ?? 18;
      final autoAddMinute = prefs.getInt('auto_add_minute') ?? 0;
      _autoAddTime = TimeOfDay(hour: autoAddHour, minute: autoAddMinute);

      _notificationsAllowed = allowed;
      _isLoadingPrefs = false;
    });
  }

  Future<void> _updateNudge({
    bool? enabled,
    TimeOfDay? time,
    bool? isDaily,
    int? dayOfWeek,
  }) async {
    final targetEnabled = enabled ?? _nudgeEnabled;
    final targetTime = time ?? _nudgeTime;
    final targetDaily = isDaily ?? _isDaily;
    final targetDay = dayOfWeek ?? _dayOfWeek;

    SharedPreferences.getInstance().then((prefs) {
      prefs.setBool('nudge_enabled', targetEnabled);
      prefs.setInt('nudge_hour', targetTime.hour);
      prefs.setInt('nudge_minute', targetTime.minute);
      prefs.setBool('nudge_is_daily', targetDaily);
      prefs.setInt('nudge_day_of_week', targetDay);
    });

    if (targetEnabled) {
      await _notificationService.scheduleOdometerNudge(
        hour: targetTime.hour,
        minute: targetTime.minute,
        isDaily: targetDaily,
        dayOfWeek: targetDay,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Reminders scheduled successfully.')),
        );
      }
    } else {
      await _notificationService.cancelAll();
      if (mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Reminders disabled.')));
      }
    }
  }

  Future<void> _exportData() async {
    final path = await widget.state.storage.exportData();
    if (path.isNotEmpty) {
      final xFile = XFile(path);
      await SharePlus.instance.share(
        ShareParams(files: [xFile], text: 'My Eloto Garage Backup'),
      );
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No data found to export.')),
        );
      }
    }
  }

  Future<void> _importData() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.any,
      withData: true,
    );

    if (result != null && result.files.single.path != null) {
      bool success = false;
      try {
        String contents;
        if (result.files.single.bytes != null) {
          contents = utf8.decode(result.files.single.bytes!);
        } else {
          contents = await File(result.files.single.path!).readAsString();
        }
        success = await widget.state.storage.importDataString(contents);
      } catch (e) {
        debugPrint("Error reading import file: $e");
      }

      if (success) {
        await widget.state.reloadFromDisk();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Data imported successfully!')),
          );
          Navigator.pop(context);
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to import data. Invalid format.'),
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Settings',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: _isLoadingPrefs
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const SectionHeader(title: 'Reminders'),
                if (!_notificationsAllowed)
                  CleanCard(
                    child: Column(
                      children: [
                        const Icon(
                          Icons.notifications_paused_outlined,
                          size: 48,
                          color: Colors.orange,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Notifications Disabled',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'For the best experience, please activate notifications to receive maintenance reminders and automatic update alerts.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 14),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () async {
                            await _notificationService.requestPermissions();
                            final allowed = await _notificationService
                                .checkNotificationPermission();
                            setState(() {
                              _notificationsAllowed = allowed;
                            });
                          },
                          child: const Text('Enable Notifications'),
                        ),
                      ],
                    ),
                  )
                else
                  CleanCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SwitchListTile(
                          title: const Text('Enable Nudges'),
                          subtitle: const Text(
                            'Get reminded to log your odometer.',
                          ),
                          value: _nudgeEnabled,
                          inactiveTrackColor: Theme.of(context)
                              .colorScheme
                              .surfaceContainerHighest
                              .withValues(alpha: 0.5),
                          onChanged: (val) {
                            setState(() => _nudgeEnabled = val);
                            _updateNudge(enabled: val);
                          },
                          contentPadding: EdgeInsets.zero,
                        ),
                        if (_nudgeEnabled) ...[
                          const Divider(),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Frequency'),
                            trailing: DropdownButton<bool>(
                              value: _isDaily,
                              underline: const SizedBox(),
                              items: const [
                                DropdownMenuItem(
                                  value: false,
                                  child: Text('Weekly'),
                                ),
                                DropdownMenuItem(
                                  value: true,
                                  child: Text('Daily'),
                                ),
                              ],
                              onChanged: (val) {
                                if (val != null) {
                                  setState(() => _isDaily = val);
                                  _updateNudge(isDaily: val);
                                }
                              },
                            ),
                          ),
                          if (!_isDaily)
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text('Day of Week'),
                              trailing: DropdownButton<int>(
                                value: _dayOfWeek,
                                underline: const SizedBox(),
                                items: const [
                                  DropdownMenuItem(
                                    value: 1,
                                    child: Text('Monday'),
                                  ),
                                  DropdownMenuItem(
                                    value: 2,
                                    child: Text('Tuesday'),
                                  ),
                                  DropdownMenuItem(
                                    value: 3,
                                    child: Text('Wednesday'),
                                  ),
                                  DropdownMenuItem(
                                    value: 4,
                                    child: Text('Thursday'),
                                  ),
                                  DropdownMenuItem(
                                    value: 5,
                                    child: Text('Friday'),
                                  ),
                                  DropdownMenuItem(
                                    value: 6,
                                    child: Text('Saturday'),
                                  ),
                                  DropdownMenuItem(
                                    value: 7,
                                    child: Text('Sunday'),
                                  ),
                                ],
                                onChanged: (val) {
                                  if (val != null) {
                                    setState(() => _dayOfWeek = val);
                                    _updateNudge(dayOfWeek: val);
                                  }
                                },
                              ),
                            ),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Time'),
                            trailing: TextButton(
                              child: Text(_nudgeTime.format(context)),
                              onPressed: () async {
                                final time = await showTimePicker(
                                  context: context,
                                  initialTime: _nudgeTime,
                                );
                                if (time != null) {
                                  setState(() => _nudgeTime = time);
                                  _updateNudge(time: time);
                                }
                              },
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                const SizedBox(height: 16),
                const SectionHeader(title: 'Automated Mileage'),
                CleanCard(
                  child: Column(
                    children: [
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Auto-add Time'),
                        subtitle: const Text(
                          'Time to automatically add estimated daily mileage.',
                        ),
                        trailing: TextButton(
                          child: Text(_autoAddTime.format(context)),
                          onPressed: () async {
                            final time = await showTimePicker(
                              context: context,
                              initialTime: _autoAddTime,
                            );
                            if (time != null) {
                              setState(() => _autoAddTime = time);
                              final prefs =
                                  await SharedPreferences.getInstance();
                              prefs.setInt('auto_add_hour', time.hour);
                              prefs.setInt('auto_add_minute', time.minute);
                              widget.state.syncAutomatedMileage();
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),
                const SectionHeader(title: 'Appearance'),
                CleanCard(
                  child: Column(
                    children: [
                      ValueListenableBuilder<ThemeMode>(
                        valueListenable: themeNotifier,
                        builder: (context, currentTheme, _) {
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Theme'),
                            trailing: DropdownButton<ThemeMode>(
                              value: currentTheme,
                              underline: const SizedBox(),
                              items: const [
                                DropdownMenuItem(
                                  value: ThemeMode.system,
                                  child: Text('System'),
                                ),
                                DropdownMenuItem(
                                  value: ThemeMode.light,
                                  child: Text('Light'),
                                ),
                                DropdownMenuItem(
                                  value: ThemeMode.dark,
                                  child: Text('Dark'),
                                ),
                              ],
                              onChanged: (val) {
                                if (val != null) {
                                  themeNotifier.setTheme(val);
                                }
                              },
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),
                const SectionHeader(title: 'Data Migration'),
                CleanCard(
                  child: Column(
                    children: [
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.upload_file),
                        title: const Text('Export Garage Data'),
                        subtitle: const Text(
                          'Save or share your data as a JSON file.',
                        ),
                        onTap: _exportData,
                      ),
                      const Divider(),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.download),
                        title: const Text('Import Garage Data'),
                        subtitle: const Text(
                          'Restore your data from a JSON file.',
                        ),
                        onTap: _importData,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const SectionHeader(title: 'App Maintenance'),
                CleanCard(
                  child: Column(
                    children: [
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.build_circle_outlined),
                        title: const Text('Maintenance Page'),
                        subtitle: const Text(
                          'Developer tools, support links, and app actions.',
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const MaintenanceScreen(),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),
                Center(
                  child: Column(
                    children: [
                      Text(
                        'Eloto v0.1.0',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Developed by Abdullah Afif Habiburrohman',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      Text(
                        'me@afif.dev',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
    );
  }
}
