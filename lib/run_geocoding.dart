import 'dart:io';
import 'package:flutter/widgets.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'utils/geocode_all_comercios.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  print('🚀 Iniciant Firebase...');
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  print('📍 Començant geocodificació de tots els comerços...\n');
  await GeocodeAllComercios().geocodeAll();

  print('\n✅ Script finalitzat. Sortint...');
  exit(0);
}
