import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/models.dart';
import '../state/garage_state.dart';
import 'widgets.dart';
import 'odometer_history_screen.dart';
import 'vehicle_dialogs.dart';

class VehicleDetailScreen extends StatefulWidget {
  final GarageState state;
  final String vehicleId;

  const VehicleDetailScreen({
    super.key,
    required this.state,
    required this.vehicleId,
  });

  @override
  State<VehicleDetailScreen> createState() => _VehicleDetailScreenState();
}

class _VehicleDetailScreenState extends State<VehicleDetailScreen> {
  final _dateFormat = DateFormat.yMMMd();
  final Set<String> _selectedSchedules = {};

  void _toggleSelection(String id) {
    setState(() {
      if (_selectedSchedules.contains(id)) {
        _selectedSchedules.remove(id);
      } else {
        _selectedSchedules.add(id);
      }
    });
  }

  void _clearSelection() {
    setState(() {
      _selectedSchedules.clear();
    });
  }

  void _deleteSelectedSchedules(Vehicle vehicle) {
    final updatedSchedules = vehicle.schedules
        .where((s) => !_selectedSchedules.contains(s.id))
        .toList();
    widget.state.updateVehicle(vehicle.copyWith(schedules: updatedSchedules));
    _clearSelection();
  }

  Vehicle? _getVehicle() {
    try {
      return widget.state.vehicles.firstWhere((v) => v.id == widget.vehicleId);
    } catch (e) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final vehicle = _getVehicle();

        if (vehicle == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Not Found')),
            body: const Center(child: Text('Vehicle not found')),
          );
        }

        return Scaffold(
          appBar: _selectedSchedules.isNotEmpty
              ? AppBar(
                  leading: IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: _clearSelection,
                  ),
                  title: Text('${_selectedSchedules.length} Selected'),
                  actions: [
                    if (_selectedSchedules.length == 1)
                      IconButton(
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () {
                          final id = _selectedSchedules.first;
                          final schedule = vehicle.schedules.firstWhere(
                            (s) => s.id == id,
                          );
                          showEditScheduleDialog(
                            context: context,
                            state: widget.state,
                            vehicle: vehicle,
                            schedule: schedule,
                            onSaved: _clearSelection,
                          );
                        },
                      ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => _deleteSelectedSchedules(vehicle),
                    ),
                  ],
                )
              : AppBar(
                  title: Text(
                    vehicle.name,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  actions: [
                    IconButton(
                      icon: const Icon(Icons.history_outlined),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                OdometerHistoryScreen(vehicle: vehicle),
                          ),
                        );
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () => showEditVehicleDialog(
                        context: context,
                        state: widget.state,
                        vehicle: vehicle,
                      ),
                    ),
                  ],
                ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CleanCard(
                  child: Column(
                    children: [
                      Text(
                        'Current Mileage',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        vehicle.currentMileage.toStringAsFixed(0),
                        style: Theme.of(context).textTheme.displayMedium,
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () => showLogMileageDialog(
                            context: context,
                            state: widget.state,
                            vehicle: vehicle,
                          ),
                          icon: const Icon(Icons.speed),
                          label: const Text('Adjust Mileage'),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),
                SectionHeader(
                  title: 'Maintenance Schedules',
                  action: IconButton(
                    icon: const Icon(Icons.add),
                    onPressed: () => showAddScheduleDialog(
                      context: context,
                      state: widget.state,
                      vehicle: vehicle,
                    ),
                  ),
                ),

                if (vehicle.schedules.isEmpty)
                  const EmptyState(
                    title: 'No schedules yet',
                    message: 'Add an oil change or tire rotation schedule.',
                    icon: Icons.build_circle_outlined,
                  )
                else
                  ...vehicle.schedules.map((schedule) {
                    final progress = schedule.getProgress(
                      vehicle.currentMileage,
                      DateTime.now(),
                    );
                    final isDue = progress >= 1.0;
                    final isSelected = _selectedSchedules.contains(schedule.id);

                    String? timeLeftText;
                    if (schedule.intervalMonths != null &&
                        schedule.intervalMonths! > 0) {
                      final lastDate =
                          schedule.lastCompletedDate ??
                          (vehicle.odometerLogs.isNotEmpty
                              ? vehicle.odometerLogs.first.date
                              : DateTime.now());
                      final dueDate = DateTime(
                        lastDate.year,
                        lastDate.month + schedule.intervalMonths!,
                        lastDate.day,
                      );
                      final remainingDays = dueDate
                          .difference(DateTime.now())
                          .inDays;
                      if (remainingDays < 0) {
                        timeLeftText = 'Overdue';
                      } else if (remainingDays == 0) {
                        timeLeftText = 'Due today';
                      } else if (remainingDays < 30) {
                        timeLeftText = '$remainingDays day(s) left';
                      } else {
                        final remainingMonths = (remainingDays / 30.0).ceil();
                        timeLeftText = '$remainingMonths month(s) left';
                      }
                    }

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12.0),
                      child: GestureDetector(
                        onLongPress: () => _toggleSelection(schedule.id),
                        onTap: () {
                          if (_selectedSchedules.isNotEmpty) {
                            _toggleSelection(schedule.id);
                          }
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            color: Theme.of(context).cardTheme.color,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: isSelected
                                  ? Theme.of(context).colorScheme.primary
                                  : Theme.of(context).colorScheme.outline,
                              width: isSelected ? 2 : 1,
                            ),
                          ),
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      schedule.title,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.titleMedium,
                                    ),
                                  ),
                                  if (timeLeftText != null)
                                    Padding(
                                      padding: const EdgeInsets.only(
                                        right: 8.0,
                                      ),
                                      child: Text(
                                        timeLeftText,
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelSmall
                                            ?.copyWith(
                                              color: isDue
                                                  ? Theme.of(
                                                      context,
                                                    ).colorScheme.error
                                                  : null,
                                              fontWeight: FontWeight.bold,
                                            ),
                                      ),
                                    ),
                                  if (isDue)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .error
                                            .withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        'DUE',
                                        style: TextStyle(
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.error,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  if (isSelected)
                                    Padding(
                                      padding: const EdgeInsets.only(left: 8.0),
                                      child: Icon(
                                        Icons.check_circle,
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.primary,
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              LinearProgressIndicator(
                                value: progress > 1.0 ? 1.0 : progress,
                                backgroundColor: Theme.of(
                                  context,
                                ).colorScheme.outline.withValues(alpha: 0.3),
                                color: isDue
                                    ? Theme.of(context).colorScheme.error
                                    : Theme.of(context).colorScheme.primary,
                              ),
                              if (schedule.intervalMileage != null &&
                                  schedule.intervalMileage! > 0) ...[
                                const SizedBox(height: 6),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: Text(
                                    '${((vehicle.currentMileage - (schedule.lastCompletedMileage ?? 0)).clamp(0.0, double.infinity)).toStringAsFixed(0)} / ${schedule.intervalMileage!.toStringAsFixed(0)} km/mi',
                                    style: Theme.of(context).textTheme.bodySmall
                                        ?.copyWith(fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    schedule.lastCompletedDate != null
                                        ? 'Last: ${_dateFormat.format(schedule.lastCompletedDate!)}'
                                        : 'Never completed',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodySmall,
                                  ),
                                  TextButton(
                                    onPressed: () {
                                      showDialog(
                                        context: context,
                                        builder: (context) => AlertDialog(
                                          title: const Text(
                                            'Complete Maintenance',
                                          ),
                                          content: const Text(
                                            'Are you sure you want to mark this as completed?',
                                          ),
                                          actions: [
                                            TextButton(
                                              onPressed: () =>
                                                  Navigator.pop(context),
                                              child: const Text('Cancel'),
                                            ),
                                            ElevatedButton(
                                              onPressed: () {
                                                widget.state
                                                    .completeMaintenance(
                                                      vehicle.id,
                                                      schedule.id,
                                                      vehicle.currentMileage,
                                                    );
                                                Navigator.pop(context);
                                              },
                                              child: const Text('Complete'),
                                            ),
                                          ],
                                        ),
                                      );
                                    },
                                    style: TextButton.styleFrom(
                                      padding: EdgeInsets.zero,
                                      minimumSize: const Size(0, 0),
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    child: const Text('Complete Now'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
              ],
            ),
          ),
        );
      },
    );
  }
}
