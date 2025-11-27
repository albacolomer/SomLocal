import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'firebase_options.dart';
import 'package:firebase_app_check/firebase_app_check.dart';


void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  await FirebaseAppCheck.instance.activate(
    androidProvider: AndroidProvider.debug,
  );

  runApp(const SomLocalApp());
}

class SomLocalApp extends StatelessWidget {
  const SomLocalApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        appBar: AppBar(title: const Text("SomLocal - Test Firebase")),
        body: Center(
          child: ElevatedButton(
            onPressed: () async {
              await testAdminLogin();
            },
            child: const Text("Provar login admin"),
          ),
        ),
      ),
    );
  }
}

/// 🔐 Funció per provar l'autenticació de l'usuari admin
Future<void> testAdminLogin() async {
  try {
    final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: "albacolomersoler@gmail.com",       
      password: "AdminTFG", 
    );

    print("Login admin OK! UID = ${cred.user!.uid}");
  } catch (e) {
    print("Error: $e");
  }
}
