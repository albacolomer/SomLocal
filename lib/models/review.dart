import 'package:cloud_firestore/cloud_firestore.dart';

class Review {
  final String id;
  final String comercioId;
  final String clientId;
  final int rating;
  final String? comentari;
  final DateTime timestamp;
  final String clientNom;
  final String clientCognoms;
  final String? clientPhotoUrl;

  Review({
    required this.id,
    required this.comercioId,
    required this.clientId,
    required this.rating,
    this.comentari,
    required this.timestamp,
    required this.clientNom,
    required this.clientCognoms,
    this.clientPhotoUrl,
  });

  factory Review.fromFirestore(String id, Map<String, dynamic> data) {
    return Review(
      id: id,
      comercioId: data['comercioId'] as String,
      clientId: data['clientId'] as String,
      rating: data['rating'] as int,
      comentari: data['comentari'] as String?,
      timestamp: (data['timestamp'] as Timestamp).toDate(),
      clientNom: data['clientNom'] as String,
      clientCognoms: data['clientCognoms'] as String,
      clientPhotoUrl: data['clientPhotoUrl'] as String?,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'comercioId': comercioId,
      'clientId': clientId,
      'rating': rating,
      'comentari': comentari,
      'timestamp': Timestamp.fromDate(timestamp),
      'clientNom': clientNom,
      'clientCognoms': clientCognoms,
      'clientPhotoUrl': clientPhotoUrl,
    };
  }
}
