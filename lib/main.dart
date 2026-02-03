import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'firebase_options.dart';
import 'views/auth/login_view.dart';
import 'views/auth/register_role_selector.dart';
import 'views/auth/register_client_view.dart';
import 'views/auth/register_comerc_view.dart';
import 'views/auth/register_associacio_view.dart';
import 'views/auth/auth_wrapper.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: ".env");
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const SomLocalApp());
}

class SomLocalApp extends StatelessWidget {
  const SomLocalApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: const AuthWrapper(),
       routes: {
      "/register_role": (context) => const RegisterRoleSelector(),

    "/register_client": (context) => const RegisterClientView(),
    "/register_comerc": (context) => const RegisterComercView(),
    "/register_associacio": (context) => const RegisterAssociacioView(),
  },
    );
  }
}
