import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class GeocodingService {
  // Geocoding API key (loaded from .env)
  static String get _apiKey => dotenv.env['GOOGLE_MAPS_API_KEY']!;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Geocode a single address and return coordinates
  /// Returns null if geocoding fails
  Future<Map<String, double>?> geocodeAddress(String address) async {
    if (address.isEmpty) return null;

    try {
      final encodedAddress = Uri.encodeComponent(address);
      final uri = Uri.parse(
        'https://maps.googleapis.com/maps/api/geocode/json?address=$encodedAddress&key=$_apiKey',
      );

      print('🌐 Cridant Geocoding API per: $address');
      print('📍 URL: $uri');

      final response = await http.get(uri);

      print('📡 HTTP Status Code: ${response.statusCode}');

      if (response.statusCode != 200) {
        print('❌ HTTP Error ${response.statusCode}');
        print('Response body: ${response.body}');
        return null;
      }

      final data = jsonDecode(response.body);
      final status = data['status'] as String;

      print('📊 Google API Status: $status');

      // Diagnòstic detallat segons el status
      if (status == 'REQUEST_DENIED') {
        print('🚫 REQUEST_DENIED');
        print('   Error message: ${data['error_message'] ?? 'No error message'}');
        print('   Possible causes:');
        print('   - API key no vàlida');
        print('   - Geocoding API no habilitada al projecte');
        print('   - Restriccions de l\'API key massa estrictes');
        return null;
      }

      if (status == 'OVER_QUERY_LIMIT') {
        print('⚠️ OVER_QUERY_LIMIT');
        print('   Has excedit la quota diària');
        return null;
      }

      if (status == 'ZERO_RESULTS') {
        print('🔍 ZERO_RESULTS');
        print('   No s\'ha trobat cap resultat per: $address');
        print('   L\'adreça pot ser massa genèrica o incorrecta');
        return null;
      }

      if (status == 'INVALID_REQUEST') {
        print('⚠️ INVALID_REQUEST');
        print('   Format de petició incorrecte');
        return null;
      }

      if (status != 'OK') {
        print('❌ Status desconegut: $status');
        print('Full response: ${response.body}');
        return null;
      }

      // Si arribem aquí, status == 'OK'
      final results = data['results'] as List;

      if (results.isEmpty) {
        print('❌ OK status però resultats buits');
        return null;
      }

      final location = results[0]['geometry']['location'];
      final lat = location['lat'] as double;
      final lng = location['lng'] as double;

      print('✅ Coordenades trobades!');
      print('   Latitude: $lat');
      print('   Longitude: $lng');
      print('   Formatted address: ${results[0]['formatted_address']}');

      return {
        'latitude': lat,
        'longitude': lng,
      };
    } catch (e, stackTrace) {
      print('❌ Exception durant geocoding:');
      print('   Error: $e');
      print('   Stack trace: $stackTrace');
      return null;
    }
  }

  /// Geocode a commerce and update Firestore
  /// Returns true if successful
  Future<bool> geocodeComercio(String comercioId, String address) async {
    final coords = await geocodeAddress(address);

    if (coords == null) {
      // Mark as geocoded=false to avoid retrying immediately
      await _firestore.collection('comercos').doc(comercioId).update({
        'geocoded': false,
        'geocode_timestamp': FieldValue.serverTimestamp(),
      });
      return false;
    }

    // Update Firestore with coordinates
    await _firestore.collection('comercos').doc(comercioId).update({
      'latitude': coords['latitude'],
      'longitude': coords['longitude'],
      'geocoded': true,
      'geocode_timestamp': FieldValue.serverTimestamp(),
    });

    return true;
  }

  /// Batch geocode multiple commerces that don't have coordinates
  /// Used for initial data population or background updates
  Future<void> geocodeAllComercios() async {
    final snapshot = await _firestore
        .collection('comercos')
        .where('geocoded', isEqualTo: false)
        .get();

    for (var doc in snapshot.docs) {
      final data = doc.data();
      final address = data['adreca'] as String?;

      if (address != null && address.isNotEmpty) {
        await geocodeComercio(doc.id, address);
        // Add delay to avoid hitting API rate limits
        await Future.delayed(const Duration(milliseconds: 200));
      }
    }
  }

  /// Geocode on-demand if commerce doesn't have coordinates
  /// Returns coordinates or null
  Future<Map<String, double>?> ensureComercioGeocoded(
    String comercioId,
    String address,
    bool? currentlyGeocoded,
  ) async {
    // If already geocoded recently (within 30 days), skip
    if (currentlyGeocoded == true) {
      return null;
    }

    return await geocodeAddress(address);
  }
}
