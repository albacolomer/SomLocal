import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:somlocal/services/geocoding_service.dart';

class GeocodeAllComercios {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final GeocodingService _geocodingService = GeocodingService();

  Future<void> geocodeAll() async {
    print('🗺️  Iniciant geocodificació de tots els comerços...');

    final snapshot = await _firestore.collection('comercos').get();
    final total = snapshot.docs.length;
    var processed = 0;
    var success = 0;
    var failed = 0;
    var skipped = 0;

    for (var doc in snapshot.docs) {
      processed++;
      final data = doc.data();
      final nom = data['nom'] ?? 'Sense nom';
      final adreca = data['adreca'] as String?;
      final latitude = data['latitude'];
      final geocoded = data['geocoded'] as bool?;

      // Skip if already has coordinates
      if (latitude != null && geocoded == true) {
        print('[$processed/$total] ⏭️  Saltant $nom (ja té coordenades)');
        skipped++;
        continue;
      }

      // Skip if no address
      if (adreca == null || adreca.isEmpty) {
        print('[$processed/$total] ⚠️  Saltant $nom (sense adreça)');
        skipped++;
        continue;
      }

      print('[$processed/$total] 🔍 Geocodificant $nom ($adreca)...');

      try {
        final result = await _geocodingService.geocodeComercio(doc.id, adreca);

        if (result) {
          print('[$processed/$total] ✅ Èxit: $nom');
          success++;
        } else {
          print('[$processed/$total] ❌ Falla: $nom');
          failed++;
        }

        // Delay to avoid API rate limits
        await Future.delayed(const Duration(milliseconds: 200));
      } catch (e) {
        print('[$processed/$total] ❌ Error geocodificant $nom: $e');
        failed++;
      }
    }

    print('\n📊 Resum de geocodificació:');
    print('   Total comerços: $total');
    print('   ✅ Geocodificats correctament: $success');
    print('   ❌ Errors: $failed');
    print('   ⏭️  Saltats (ja tenien coordenades o sense adreça): $skipped');
    print('🎉 Procés completat!');
  }
}
