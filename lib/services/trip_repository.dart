import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/trip_model.dart';

class TripRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _tripsCollection {
    final user = _auth.currentUser;
    if (user == null) throw Exception('Please login first.');

    return _firestore
        .collection('users')
        .doc(user.uid)
        .collection('trips');
  }

  Future<bool> addTrip(TripModel trip) async {
    final name = trip.tripName.trim();

    final duplicate = await _tripsCollection
        .where('tripName', isEqualTo: name)
        .limit(1)
        .get();

    if (duplicate.docs.isNotEmpty) return false;

    await _tripsCollection.add({
      'tripName': name,
      'startLocation': trip.startLocation.trim(),
      'distance': trip.distance,
      'duration': trip.duration,
      'isFavorite': trip.isFavorite,
      'transportMode': trip.transportMode,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    return true;
  }

  Stream<List<TripModel>> getTrips() {
    return _tripsCollection
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
          .map((doc) => TripModel.fromMap(doc.id, doc.data()))
          .toList(),
    );
  }

  Future<bool> updateTrip(TripModel trip) async {
    final name = trip.tripName.trim();

    final duplicate = await _tripsCollection
        .where('tripName', isEqualTo: name)
        .limit(2)
        .get();

    final alreadyExists =
    duplicate.docs.any((doc) => doc.id != trip.id);

    if (alreadyExists) return false;

    await _tripsCollection.doc(trip.id).update({
      'tripName': name,
      'startLocation': trip.startLocation.trim(),
      'distance': trip.distance,
      'duration': trip.duration,
      'isFavorite': trip.isFavorite,
      'transportMode': trip.transportMode,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    return true;
  }

  Future<void> deleteTrip(String tripId) async {
    await _tripsCollection.doc(tripId).delete();
  }
}