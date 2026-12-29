import 'package:flutter/foundation.dart';
import '../models/trip_model.dart';
import '../services/trip_repository.dart';

class TripViewModel extends ChangeNotifier {
  final TripRepository _repository = TripRepository();

  Stream<List<TripModel>> getTrips() {
    return _repository.getTrips();
  }

  Future<bool> addTrip(TripModel trip) async {
    try {
      return await _repository.addTrip(trip);
    } catch (e) {
      rethrow;
    }
  }

  Future<bool> updateTrip(TripModel trip) async {
    try {
      return await _repository.updateTrip(trip);
    } catch (e) {
      rethrow;
    }
  }

  Future<void> deleteTrip(String tripId) async {
    try {
      await _repository.deleteTrip(tripId);
    } catch (e) {
      rethrow;
    }
  }
}