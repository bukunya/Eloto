import 'package:flutter/material.dart';
import '../models/models.dart';
import '../state/garage_state.dart';

void showEditScheduleDialog({
  required BuildContext context,
  required GarageState state,
  required Vehicle vehicle,
  required MaintenanceSchedule schedule,
  required VoidCallback onSaved,
}) {
  final titleController = TextEditingController(text: schedule.title);
  final mileageIntervalController = TextEditingController(
    text: schedule.intervalMileage?.toStringAsFixed(0) ?? '',
  );
  final monthIntervalController = TextEditingController(
    text: schedule.intervalMonths?.toString() ?? '',
  );

  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Edit Maintenance'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleController,
              decoration: const InputDecoration(
                labelText: 'Title (e.g. Oil Change)',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: mileageIntervalController,
              decoration: const InputDecoration(
                labelText: 'Mileage Interval (optional)',
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: monthIntervalController,
              decoration: const InputDecoration(
                labelText: 'Months Interval (optional)',
              ),
              keyboardType: TextInputType.number,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            final title = titleController.text.trim();
            if (title.isNotEmpty) {
              final mInterval = double.tryParse(
                mileageIntervalController.text.trim(),
              );
              final tInterval = int.tryParse(
                monthIntervalController.text.trim(),
              );

              final scheduleIndex = vehicle.schedules.indexWhere(
                (s) => s.id == schedule.id,
              );
              if (scheduleIndex != -1) {
                final updatedSchedule = schedule.copyWith(
                  title: title,
                  intervalMileage: mInterval,
                  intervalMonths: tInterval,
                );
                final updatedSchedules = List<MaintenanceSchedule>.from(
                  vehicle.schedules,
                );
                updatedSchedules[scheduleIndex] = updatedSchedule;
                state.updateVehicle(
                  vehicle.copyWith(schedules: updatedSchedules),
                );
              }
              Navigator.pop(context);
              onSaved();
            }
          },
          child: const Text('Save'),
        ),
      ],
    ),
  );
}

void showEditVehicleDialog({
  required BuildContext context,
  required GarageState state,
  required Vehicle vehicle,
}) {
  final nameController = TextEditingController(text: vehicle.name);
  final descriptionController = TextEditingController(
    text: vehicle.description,
  );
  final plateController = TextEditingController(text: vehicle.plateNumber);
  final estimateController = TextEditingController(
    text: vehicle.dailyMileageEstimate?.toString() ?? '',
  );
  String vehicleType = vehicle.vehicleType;

  showDialog(
    context: context,
    builder: (context) {
      return StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Edit Vehicle'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Vehicle Name',
                  ),
                ),
                const SizedBox(height: 12),
                InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Vehicle Type',
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: vehicleType,
                      isExpanded: true,
                      items: const [
                        DropdownMenuItem(value: 'car', child: Text('Car')),
                        DropdownMenuItem(
                          value: 'motorbike',
                          child: Text('Motorbike'),
                        ),
                        DropdownMenuItem(
                          value: 'bicycle',
                          child: Text('Bicycle'),
                        ),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          setState(() => vehicleType = val);
                        }
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: plateController,
                  decoration: const InputDecoration(
                    labelText: 'Plate Number (optional)',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descriptionController,
                  decoration: const InputDecoration(
                    labelText: 'Description (optional)',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: estimateController,
                  decoration: const InputDecoration(
                    labelText: 'Estimated km/mi per Day (optional)',
                  ),
                  keyboardType: TextInputType.number,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final name = nameController.text.trim();
                if (name.isNotEmpty) {
                  final estimateStr = estimateController.text.trim();
                  final estimate = estimateStr.isEmpty
                      ? null
                      : double.tryParse(estimateStr);
                  if (estimate == null || estimate >= 0) {
                    final updatedVehicle = vehicle.copyWith(
                      name: name,
                      description: descriptionController.text.trim().isEmpty
                          ? null
                          : descriptionController.text.trim(),
                      plateNumber: plateController.text.trim().isEmpty
                          ? null
                          : plateController.text.trim(),
                      vehicleType: vehicleType,
                      dailyMileageEstimate: estimate,
                    );
                    state.updateVehicle(updatedVehicle);
                    Navigator.pop(context);
                  }
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      );
    },
  );
}

void showLogMileageDialog({
  required BuildContext context,
  required GarageState state,
  required Vehicle vehicle,
}) {
  final controller = TextEditingController(
    text: vehicle.currentMileage.toStringAsFixed(0),
  );
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Adjust Mileage'),
      content: TextField(
        controller: controller,
        decoration: const InputDecoration(labelText: 'New Mileage (km/mi)'),
        keyboardType: TextInputType.number,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            final mileageStr = controller.text.trim();
            if (mileageStr.isNotEmpty) {
              final mileage = double.tryParse(mileageStr);
              if (mileage != null && mileage >= 0) {
                state.addOdometerLog(vehicle.id, mileage);
                Navigator.pop(context);
              }
            }
          },
          child: const Text('Log'),
        ),
      ],
    ),
  );
}

void showAddScheduleDialog({
  required BuildContext context,
  required GarageState state,
  required Vehicle vehicle,
}) {
  final titleController = TextEditingController();
  final mileageIntervalController = TextEditingController();
  final monthIntervalController = TextEditingController();

  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Add Maintenance'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleController,
              decoration: const InputDecoration(
                labelText: 'Title (e.g. Oil Change)',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: mileageIntervalController,
              decoration: const InputDecoration(
                labelText: 'Mileage Interval (optional)',
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: monthIntervalController,
              decoration: const InputDecoration(
                labelText: 'Months Interval (optional)',
              ),
              keyboardType: TextInputType.number,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            final title = titleController.text.trim();
            if (title.isNotEmpty) {
              final mInterval = double.tryParse(
                mileageIntervalController.text.trim(),
              );
              final tInterval = int.tryParse(
                monthIntervalController.text.trim(),
              );

              final schedule = MaintenanceSchedule(
                title: title,
                intervalMileage: mInterval,
                intervalMonths: tInterval,
                lastCompletedDate: DateTime.now(),
                lastCompletedMileage: vehicle.currentMileage,
              );

              state.addMaintenanceSchedule(vehicle.id, schedule);
              Navigator.pop(context);
            }
          },
          child: const Text('Add'),
        ),
      ],
    ),
  );
}

void showAddVehicleDialog({
  required BuildContext context,
  required GarageState state,
}) {
  final nameController = TextEditingController();
  final descriptionController = TextEditingController();
  final plateController = TextEditingController();
  final mileageController = TextEditingController();
  final estimateController = TextEditingController();
  String vehicleType = 'car';

  showDialog(
    context: context,
    builder: (context) {
      return StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Add Vehicle'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Vehicle Name (e.g. Honda Civic)',
                  ),
                ),
                const SizedBox(height: 12),
                InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Vehicle Type',
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: vehicleType,
                      isExpanded: true,
                      items: const [
                        DropdownMenuItem(value: 'car', child: Text('Car')),
                        DropdownMenuItem(
                          value: 'motorbike',
                          child: Text('Motorbike'),
                        ),
                        DropdownMenuItem(
                          value: 'bicycle',
                          child: Text('Bicycle'),
                        ),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          setState(() => vehicleType = val);
                        }
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: plateController,
                  decoration: const InputDecoration(
                    labelText: 'Plate Number (optional)',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descriptionController,
                  decoration: const InputDecoration(
                    labelText: 'Description (optional)',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: mileageController,
                  decoration: const InputDecoration(
                    labelText: 'Current Mileage (km/mi)',
                  ),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: estimateController,
                  decoration: const InputDecoration(
                    labelText: 'Estimated km/mi per Day (optional)',
                  ),
                  keyboardType: TextInputType.number,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final name = nameController.text.trim();
                final mileageStr = mileageController.text.trim();
                if (name.isNotEmpty && mileageStr.isNotEmpty) {
                  final mileage = double.tryParse(mileageStr);
                  final estimateStr = estimateController.text.trim();
                  final estimate = estimateStr.isEmpty
                      ? null
                      : double.tryParse(estimateStr);
                  if (mileage != null &&
                      mileage >= 0 &&
                      (estimate == null || estimate >= 0)) {
                    final vehicle = Vehicle(
                      name: name,
                      description: descriptionController.text.trim(),
                      plateNumber: plateController.text.trim().isEmpty
                          ? null
                          : plateController.text.trim(),
                      vehicleType: vehicleType,
                      initialMileage: mileage,
                      dailyMileageEstimate: estimate,
                    );
                    state.addVehicle(vehicle);
                    Navigator.pop(context);
                  }
                }
              },
              child: const Text('Add'),
            ),
          ],
        ),
      );
    },
  );
}
