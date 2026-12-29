import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/trip_model.dart';
import '../services/trip_repository.dart';

class EditTripScreen extends StatefulWidget {
  final TripModel trip;

  const EditTripScreen({super.key, required this.trip});

  @override
  State<EditTripScreen> createState() => _EditTripScreenState();
}

class _EditTripScreenState extends State<EditTripScreen> {
  final formKey = GlobalKey<FormState>();
  final repository = TripRepository();

  late final TextEditingController nameController;
  late final TextEditingController locationController;
  late final TextEditingController distanceController;
  late final TextEditingController durationController;

  late bool favorite;
  bool saving = false;

  @override
  void initState() {
    super.initState();

    nameController = TextEditingController(text: widget.trip.tripName);
    locationController =
        TextEditingController(text: widget.trip.startLocation);
    distanceController =
        TextEditingController(text: widget.trip.distance.toString());

    durationController = TextEditingController(
      text: widget.trip.duration.toString(),
    );

    favorite = widget.trip.isFavorite;
  }

  @override
  void dispose() {
    nameController.dispose();
    locationController.dispose();
    distanceController.dispose();
    durationController.dispose();
    super.dispose();
  }

  String? validateText(String? value, String field) {
    final text = value?.trim() ?? '';

    if (text.isEmpty) return '$field is required';

    if (text.length < 2 || text.length > 50) {
      return '$field must be 2-50 characters';
    }

    return null;
  }

  String? validateDistance(String? value) {
    final number = double.tryParse(value?.trim() ?? '');

    if (number == null || number <= 0 || number > 100000) {
      return 'Enter a distance greater than 0 and up to 100000';
    }

    return null;
  }

  String? validateDuration(String? value) {
    final number = int.tryParse(value?.trim() ?? '');

    if (number == null || number < 1 || number > 86400) {
      return 'Duration must be between 1 and 86400 seconds';
    }

    return null;
  }

  Future<void> saveChanges() async {
    if (!formKey.currentState!.validate()) return;

    setState(() => saving = true);

    try {
      final updated = TripModel(
        id: widget.trip.id,
        tripName: nameController.text.trim(),
        startLocation: locationController.text.trim(),
        distance: double.parse(distanceController.text.trim()),
        duration: int.parse(durationController.text.trim()),
        isFavorite: favorite,
        transportMode: widget.trip.transportMode,
        createdAt: widget.trip.createdAt,
        updatedAt: DateTime.now(),
      );

      final success = await repository.updateTrip(updated);

      if (!mounted) return;

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Trip updated successfully'),
          ),
        );

        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Another trip already uses this name'),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Update failed: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Trip'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: formKey,
          child: Column(
            children: [
              TextFormField(
                controller: nameController,
                maxLength: 50,
                decoration: const InputDecoration(
                  labelText: 'Trip Name',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => validateText(v, 'Trip name'),
              ),

              const SizedBox(height: 12),

              TextFormField(
                controller: locationController,
                maxLength: 50,
                decoration: const InputDecoration(
                  labelText: 'Start Location',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => validateText(v, 'Location'),
              ),

              const SizedBox(height: 12),

              TextFormField(
                controller: distanceController,
                keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(
                    RegExp(r'^\d*\.?\d*$'),
                  ),
                ],
                decoration: const InputDecoration(
                  labelText: 'Distance (KM)',
                  border: OutlineInputBorder(),
                ),
                validator: validateDistance,
              ),

              const SizedBox(height: 12),

              TextFormField(
                controller: durationController,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                ],
                decoration: const InputDecoration(
                  labelText: 'Duration (Seconds)',
                  border: OutlineInputBorder(),
                ),
                validator: validateDuration,
              ),

              const SizedBox(height: 12),

              CheckboxListTile(
                value: favorite,
                onChanged: saving
                    ? null
                    : (value) {
                  setState(() => favorite = value ?? false);
                },
                title: const Text('Mark as Favorite'),
              ),

              const SizedBox(height: 20),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: saving ? null : saveChanges,
                  child: saving
                      ? const CircularProgressIndicator()
                      : const Text('Update Trip'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}