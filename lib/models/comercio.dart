import 'package:cloud_firestore/cloud_firestore.dart';

class Comercio {
  final String id;
  final String nom;
  final String categoria;
  final String adreca;
  final String? email;
  final String? telefon;
  final String? logoUrl;
  final double? latitude;
  final double? longitude;
  final bool geocoded;
  final DateTime? geocodeTimestamp;

  Comercio({
    required this.id,
    required this.nom,
    required this.categoria,
    required this.adreca,
    this.email,
    this.telefon,
    this.logoUrl,
    this.latitude,
    this.longitude,
    this.geocoded = false,
    this.geocodeTimestamp,
  });

  factory Comercio.fromFirestore(String id, Map<String, dynamic> data) {
    return Comercio(
      id: id,
      nom: data['nom'] as String,
      categoria: data['categoria'] as String,
      adreca: data['adreca'] as String,
      email: data['email'] as String?,
      telefon: data['telefon'] as String?,
      logoUrl: data['logo_url'] as String?,
      latitude: (data['latitude'] as num?)?.toDouble(),
      longitude: (data['longitude'] as num?)?.toDouble(),
      geocoded: data['geocoded'] as bool? ?? false,
      geocodeTimestamp: data['geocode_timestamp'] != null
          ? (data['geocode_timestamp'] as Timestamp).toDate()
          : null,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'nom': nom,
      'categoria': categoria,
      'adreca': adreca,
      'email': email,
      'telefon': telefon,
      'logo_url': logoUrl,
      'latitude': latitude,
      'longitude': longitude,
      'geocoded': geocoded,
      'geocode_timestamp': geocodeTimestamp != null
          ? Timestamp.fromDate(geocodeTimestamp!)
          : null,
    };
  }

  bool get hasCoordinates => latitude != null && longitude != null;
}
