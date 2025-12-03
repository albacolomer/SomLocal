import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:somlocal/views/client/client_home.dart';
import 'package:somlocal/views/comerç/comerc_home.dart';
import 'package:somlocal/views/associacio/associacio_home.dart';
import 'package:somlocal/views/admin/admin_panel.dart';
import 'package:somlocal/views/auth/login_view.dart';

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  Future<String?> _getUserRole(String uid) async {
    final db = FirebaseFirestore.instance;
  
    // Provar col·lecció "clients"
    final client = await db.collection("clients").doc(uid).get();
    if (client.exists) return "client";

    // Provar col·lecció "comercos"
    final comerc = await db.collection("comercos").doc(uid).get();
    if (comerc.exists) return "comerc";

    // Provar col·lecció "associacions"
    final assoc = await db.collection("associacions").doc(uid).get();
    if (assoc.exists) return "associacio";

    // Provar admin
    final admin = await db.collection("admins").doc(uid).get();
    if (admin.exists) return "admin";

    return null; // No trobat
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        // 🔄 Encara carregant
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        // ❌ No hi ha ningú loguejat → Login
        if (!snapshot.hasData) {
          return const LoginView();
        }

        // ✔ Usuari loguejat → mirar el rol
        final user = snapshot.data!;
        
        return FutureBuilder<String?>(
          future: _getUserRole(user.uid),
          builder: (context, roleSnapshot) {

            if (roleSnapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }

            final role = roleSnapshot.data;

            switch (role) {
              case "client":
                return const ClientHomeView();
              case "comerc":
                return const ComercHomeView();
              case "associacio":
                return const AssociacioHomeView();
              case "admin":
                return const AdminPanelView();
              default:
                return Scaffold(
                  body: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          "Error: No s'ha pogut determinar el rol de l'usuari.",
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 16),
                        ),
                        const SizedBox(height: 20),
                        ElevatedButton(
                          onPressed: () async {
                            await FirebaseAuth.instance.signOut();
                          },
                          child: const Text("Tornar a login"),
                        ),
                      ],
                    ),
                  ),
                );
            }
          },
        );
      },
    );
  }
}
