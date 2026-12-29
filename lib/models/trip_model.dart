import 'package:cloud_firestore/cloud_firestore.dart';

class TripModel {
  final String id;
  final String tripName;
  final String startLocation;
  final double distance;
  final int duration;
  final bool isFavorite;
  final String transportMode;
  final DateTime createdAt;
  final DateTime updatedAt;

  TripModel({
    required this.id,
    required this.tripName,
    required this.startLocation,
    required this.distance,
    required this.duration,
    required this.isFavorite,
    this.transportMode = 'Driving',
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'tripName': tripName,
      'startLocation': startLocation,
      'distance': distance,
      'duration': duration,
      'isFavorite': isFavorite,
      'transportMode': transportMode,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  factory TripModel.fromMap(String id, Map<String, dynamic> map) {
    DateTime readDate(dynamic value) {
      if (value is Timestamp) return value.toDate();
      if (value is DateTime) return value;
      return DateTime.now();
    }

    return TripModel(
      id: id,
      tripName: map['tripName']?.toString() ?? '',
      startLocation: map['startLocation']?.toString() ?? '',
      distance: (map['distance'] as num?)?.toDouble() ?? 0.0,
      duration: (map['duration'] as num?)?.toInt() ?? 0,
      isFavorite: map['isFavorite'] as bool? ?? false,
      transportMode: map['transportMode']?.toString() ?? 'Driving',
      createdAt: readDate(map['createdAt']),
      updatedAt: readDate(map['updatedAt']),
    );
  }
}