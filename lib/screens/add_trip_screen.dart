import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/trip_model.dart';
import '../viewmodels/trip_view_model.dart';

class AddTripScreen extends StatefulWidget {
  const AddTripScreen({super.key});

  @override
  State<AddTripScreen> createState() => _AddTripScreenState();
}

class _AddTripScreenState extends State<AddTripScreen> {
  final _formKey = GlobalKey<FormState>();

  final _tripNameController = TextEditingController();
  final _locationController = TextEditingController();
  final _distanceController = TextEditingController();
  final _durationController = TextEditingController();

  final TripViewModel _viewModel = TripViewModel();

  bool _isFavorite = false;
  bool _isSaving = false;

  @override
  void dispose() {
    _tripNameController.dispose();
    _locationController.dispose();
    _distanceController.dispose();
    _durationController.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  String? validateText(String? value, String fieldName) {
    final text = value?.trim() ?? '';

    if (text.isEmpty) return '$fieldName is required';

    if (text.length < 2 || text.length > 50) {
      return '$fieldName must be 2-50 characters';
    }

    return null;
  }

  String? validateDistance(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Distance is required';
    }

    final distance = double.tryParse(value.trim());

    if (distance == null || distance <= 0 || distance > 100000) {
      return 'Enter a valid distance greater than 0';
    }

    return null;
  }

  String? validateDuration(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Duration is required';
    }

    final duration = int.tryParse(value.trim());

    if (duration == null || duration < 1 || duration > 1440) {
      return 'Duration must be between 1 and 1440 minutes';
    }

    return null;
  }

  Future<void> _saveTrip() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      final now = DateTime.now();

      final trip = TripModel(
        id: '',
        tripName: _tripNameController.text.trim(),
        startLocation: _locationController.text.trim(),
        distance: double.parse(_distanceController.text.trim()),
        duration: int.parse(_durationController.text.trim()) * 60,
        isFavorite: _isFavorite,
        transportMode: 'Driving',
        createdAt: now,
        updatedAt: now,
      );

      final success = await _viewModel.addTrip(trip);

      if (!mounted) return;

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Trip added successfully!'),
            backgroundColor: Colors.green,
          ),
        );

        Navigator.pop(context, true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('A trip with this name already exists!'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to save trip: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add New Trip'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(
                Icons.route,
                size: 65,
                color: Colors.blue,
              ),
              const SizedBox(height: 10),
              const Text(
                'Enter Your Trip Details',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 25),

              TextFormField(
                controller: _tripNameController,
                maxLength: 50,
                decoration: const InputDecoration(
                  labelText: 'Trip Name',
                  hintText: 'e.g. University Trip',
                  prefixIcon: Icon(Icons.title),
                  border: OutlineInputBorder(),
                ),
                validator: (value) => validateText(value, 'Trip name'),
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _locationController,
                maxLength: 50,
                decoration: const InputDecoration(
                  labelText: 'Start Location',
                  hintText: 'e.g. Lahore',
                  prefixIcon: Icon(Icons.location_on),
                  border: OutlineInputBorder(),
                ),
                validator: (value) => validateText(value, 'Location'),
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _distanceController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(
                    RegExp(r'^\d*\.?\d*$'),
                  ),
                ],
                decoration: const InputDecoration(
                  labelText: 'Distance (KM)',
                  hintText: 'e.g. 15.5',
                  prefixIcon: Icon(Icons.speed),
                  border: OutlineInputBorder(),
                ),
                validator: validateDistance,
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _durationController,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                ],
                decoration: const InputDecoration(
                  labelText: 'Duration (Minutes)',
                  hintText: 'e.g. 30',
                  prefixIcon: Icon(Icons.timer),
                  border: OutlineInputBorder(),
                ),
                validator: validateDuration,
              ),
              const SizedBox(height: 10),

              CheckboxListTile(
                value: _isFavorite,
                onChanged: _isSaving
                    ? null
                    : (value) {
                  setState(() {
                    _isFavorite = value ?? false;
                  });
                },
                title: const Text('Mark as Favorite'),
                secondary: const Icon(
                  Icons.favorite,
                  color: Colors.red,
                ),
                contentPadding: EdgeInsets.zero,
              ),
              const SizedBox(height: 20),

              ElevatedButton(
                onPressed: _isSaving ? null : _saveTrip,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: _isSaving
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text(
                  'Save Trip',
                  style: TextStyle(fontSize: 16),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}