import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

class GPSViewModel extends ChangeNotifier {
  Timer? _timer;
  StreamSubscription<Position>? _gpsSubscription;

  int seconds = 0;
  double distance = 0;
  double currentSpeedKmh = 0;
  double maxSpeedKmh = 0;

  bool recording = false;
  bool gpsPermissionGranted = false;

  Position? lastPosition;
  Position? startPosition;

  String startLocationText = '';

  List<Offset> route = [];

  Future<bool> checkGPSPermission() async {
    bool serviceEnabled =
    await Geolocator.isLocationServiceEnabled();

    if (!serviceEnabled) {
      await Geolocator.openLocationSettings();
      return false;
    }

    LocationPermission permission =
    await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return false;
    }

    return true;
  }

  Future<void> startTrip() async {
    final allowed = await checkGPSPermission();

    if (!allowed) {
      throw Exception('GPS permission is required.');
    }

    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.bestForNavigation,
      ),
    );

    _timer?.cancel();
    await _gpsSubscription?.cancel();

    seconds = 0;
    distance = 0;
    currentSpeedKmh = 0;
    maxSpeedKmh = 0;

    recording = true;
    gpsPermissionGranted = true;

    startPosition = position;
    lastPosition = position;

    startLocationText =
    '${position.latitude.toStringAsFixed(5)}, '
        '${position.longitude.toStringAsFixed(5)}';

    route = [
      Offset(position.longitude, position.latitude),
    ];

    notifyListeners();

    _startGPSUpdates();

    _timer = Timer.periodic(
      const Duration(seconds: 1),
          (_) {
        if (!recording) return;

        seconds++;
        notifyListeners();
      },
    );
  }

  void _startGPSUpdates() {
    _gpsSubscription?.cancel();

    const settings = LocationSettings(
      accuracy: LocationAccuracy.bestForNavigation,
      distanceFilter: 2,
    );

    _gpsSubscription = Geolocator.getPositionStream(
      locationSettings: settings,
    ).listen((position) {
      if (!recording) return;

      currentSpeedKmh = max(0, position.speed * 3.6);

      if (currentSpeedKmh > maxSpeedKmh) {
        maxSpeedKmh = currentSpeedKmh;
      }

      if (lastPosition != null) {
        final meters = Geolocator.distanceBetween(
          lastPosition!.latitude,
          lastPosition!.longitude,
          position.latitude,
          position.longitude,
        );

        if (meters > 0 && meters < 100) {
          distance += meters / 1000;
        }
      }

      lastPosition = position;

      route.add(
        Offset(position.longitude, position.latitude),
      );

      notifyListeners();
    });
  }

  void stopTrip() {
    _timer?.cancel();
    _gpsSubscription?.cancel();

    recording = false;
    currentSpeedKmh = 0;

    notifyListeners();
  }

  void resetTrip() {
    _timer?.cancel();
    _gpsSubscription?.cancel();

    seconds = 0;
    distance = 0;
    currentSpeedKmh = 0;
    maxSpeedKmh = 0;

    recording = false;
    startPosition = null;
    lastPosition = null;
    startLocationText = '';
    route = [];

    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _gpsSubscription?.cancel();
    super.dispose();
  }
}