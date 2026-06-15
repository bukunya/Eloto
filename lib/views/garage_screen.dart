import 'package:flutter/material.dart';
import '../models/models.dart';
import '../state/garage_state.dart';
import 'widgets.dart';
import 'vehicle_detail_screen.dart';
import 'settings_screen.dart';
import 'vehicle_dialogs.dart';

class GarageScreen extends StatefulWidget {
  final GarageState state;

  const GarageScreen({super.key, required this.state});

  @override
  State<GarageScreen> createState() => _GarageScreenState();
}

class _GarageScreenState extends State<GarageScreen> {
  final Set<String> _selectedVehicles = {};

  void _toggleSelection(String id) {
    setState(() {
      if (_selectedVehicles.contains(id)) {
        _selectedVehicles.remove(id);
      } else {
        _selectedVehicles.add(id);
      }
    });
  }

  void _clearSelection() {
    setState(() {
      _selectedVehicles.clear();
    });
  }

  void _deleteSelected() {
    for (final id in _selectedVehicles) {
      widget.state.deleteVehicle(id);
    }
    _clearSelection();
  }



  IconData _getVehicleIcon(String type) {
    switch (type) {
      case 'motorbike':
        return Icons.two_wheeler;
      case 'bicycle':
        return Icons.pedal_bike;
      case 'car':
      default:
        return Icons.directions_car;
    }
  }

  void _showEditVehicleDialog(Vehicle vehicle) {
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
                    final updatedVehicle = vehicle.copyWith(
                      name: name,
                      description: descriptionController.text.trim().isEmpty
                          ? null
                          : descriptionController.text.trim(),
                      plateNumber: plateController.text.trim().isEmpty
                          ? null
                          : plateController.text.trim(),
                      vehicleType: vehicleType,
                      dailyMileageEstimate: double.tryParse(estimateController.text.trim()),
                    );
                    widget.state.updateVehicle(updatedVehicle);
                    Navigator.pop(context);
                    _clearSelection();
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _selectedVehicles.isNotEmpty
          ? AppBar(
              leading: IconButton(
                icon: const Icon(Icons.close),
                onPressed: _clearSelection,
              ),
              title: Text('${_selectedVehicles.length} Selected'),
              actions: [
                if (_selectedVehicles.length == 1)
                  IconButton(
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () {
                      final id = _selectedVehicles.first;
                      final vehicle = widget.state.vehicles.firstWhere(
                        (v) => v.id == id,
                      );
                      _showEditVehicleDialog(vehicle);
                    },
                  ),
                IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: _deleteSelected,
                ),
              ],
            )
          : AppBar(
              title: const Text(
                'Your Garage',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              actions: [
                IconButton(
                  icon: const Icon(Icons.settings_outlined),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => SettingsScreen(state: widget.state),
                      ),
                    );
                  },
                ),
              ],
            ),
      body: ListenableBuilder(
        listenable: widget.state,
        builder: (context, _) {
          if (widget.state.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          final vehicles = widget.state.vehicles;

          if (vehicles.isEmpty) {
            return EmptyState(
              title: 'Your Garage is Empty',
              message:
                  'Add your first vehicle to start tracking its maintenance.',
              icon: Icons.directions_car_outlined,
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: vehicles.length,
            itemBuilder: (context, index) {
              final vehicle = vehicles[index];
              final isSelected = _selectedVehicles.contains(vehicle.id);

              return Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: GestureDetector(
                  onLongPress: () => _toggleSelection(vehicle.id),
                  onTap: () {
                    if (_selectedVehicles.isNotEmpty) {
                      _toggleSelection(vehicle.id);
                    } else {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => VehicleDetailScreen(
                            state: widget.state,
                            vehicleId: vehicle.id,
                          ),
                        ),
                      );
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
                    child: Row(
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: Theme.of(
                              context,
                            ).colorScheme.primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(28),
                          ),
                          child: Icon(
                            _getVehicleIcon(vehicle.vehicleType),
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                vehicle.name,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              if (vehicle.plateNumber != null &&
                                  vehicle.plateNumber!.isNotEmpty)
                                Text(
                                  vehicle.plateNumber!,
                                  style: Theme.of(context).textTheme.labelMedium
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                ),
                              if (vehicle.description != null &&
                                  vehicle.description!.isNotEmpty)
                                Text(
                                  vehicle.description!,
                                  style: Theme.of(context).textTheme.bodySmall,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              const SizedBox(height: 4),
                              Text(
                                '${vehicle.currentMileage.toStringAsFixed(0)} Odo',
                                style: Theme.of(context).textTheme.labelMedium
                                    ?.copyWith(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.primary,
                                    ),
                              ),
                            ],
                          ),
                        ),
                        if (isSelected)
                          Icon(
                            Icons.check_circle,
                            color: Theme.of(context).colorScheme.primary,
                          )
                        else
                          const Icon(Icons.chevron_right, color: Colors.grey),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showAddVehicleDialog(
          context: context,
          state: widget.state,
        ),
        icon: const Icon(Icons.add),
        label: const Text('Add Vehicle'),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
        elevation: 0,
      ),
    );
  }
}
