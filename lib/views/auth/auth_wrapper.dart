import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:somlocal/views/client/client_home.dart';
import 'package:somlocal/views/comerç/comerc_home.dart';
import 'package:somlocal/views/associacio/associacio_home.dart';
import 'package:somlocal/views/admin/admin_home.dart';
import 'package:somlocal/views/auth/login_view.dart';

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  String? _cachedUid;
  String? _cachedRole;
  bool _isLoadingRole = false;
  String? _roleError;

  Future<void> _showBlockedDialog() async {
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Compte bloquejat'),
        content: const Text(
          'El teu compte ha estat bloquejat. Contacta amb l\'administrador per a més informació.',
        ),
        actions: [
          TextButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await FirebaseAuth.instance.signOut();
            },
            child: const Text('Tancar sessió'),
          ),
        ],
      ),
    );
  }

  Future<void> _getUserRole(String uid) async {
    // Only fetch if UID changed or no cached role
    if (_cachedUid == uid && _cachedRole != null) {
      return;
    }

    setState(() {
      _isLoadingRole = true;
      _roleError = null;
    });

    try {
      final db = FirebaseFirestore.instance;

      // Provar col·lecció "clients" amb timeout
      final client = await db.collection("clients").doc(uid).get()
          .timeout(const Duration(seconds: 10));
      if (client.exists) {
        final data = client.data()!;
        // Check if user is blocked
        if (data['blocked'] == true) {
          WidgetsBinding.instance.addPostFrameCallback((_) async {
            if (mounted) {
              await _showBlockedDialog();
            }
          });
          return;
        }
        setState(() {
          _cachedRole = "client";
          _cachedUid = uid;
          _isLoadingRole = false;
        });
        return;
      }

      // Provar col·lecció "comercos" amb timeout
      final comerc = await db.collection("comercos").doc(uid).get()
          .timeout(const Duration(seconds: 10));
      if (comerc.exists) {
        final data = comerc.data()!;
        // Check if user is blocked
        if (data['blocked'] == true) {
          WidgetsBinding.instance.addPostFrameCallback((_) async {
            if (mounted) {
              await _showBlockedDialog();
            }
          });
          return;
        }
        setState(() {
          _cachedRole = "comerc";
          _cachedUid = uid;
          _isLoadingRole = false;
        });
        return;
      }

      // Provar col·lecció "associacions" amb timeout
      final assoc = await db.collection("associacions").doc(uid).get()
          .timeout(const Duration(seconds: 10));
      if (assoc.exists) {
        final data = assoc.data()!;
        // Check if user is blocked
        if (data['blocked'] == true) {
          WidgetsBinding.instance.addPostFrameCallback((_) async {
            if (mounted) {
              await _showBlockedDialog();
            }
          });
          return;
        }
        setState(() {
          _cachedRole = "associacio";
          _cachedUid = uid;
          _isLoadingRole = false;
        });
        return;
      }

      // Provar admin amb timeout
      final admin = await db.collection("admins").doc(uid).get()
          .timeout(const Duration(seconds: 10));
      if (admin.exists) {
        setState(() {
          _cachedRole = "admin";
          _cachedUid = uid;
          _isLoadingRole = false;
        });
        return;
      }

      // No trobat
      setState(() {
        _cachedRole = null;
        _cachedUid = uid;
        _isLoadingRole = false;
      });
    } catch (e) {
      setState(() {
        _roleError = e.toString();
        _isLoadingRole = false;
      });
    }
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
          // Clear cache on logout
          if (_cachedUid != null || _cachedRole != null) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) {
                setState(() {
                  _cachedUid = null;
                  _cachedRole = null;
                  _roleError = null;
                  _isLoadingRole = false;
                });
              }
            });
          }
          return const LoginView();
        }

        // ✔ Usuari loguejat → mirar el rol
        final user = snapshot.data!;

        // Trigger role fetch if needed
        if (_cachedUid != user.uid && !_isLoadingRole) {
          // Call after this frame to avoid calling setState during build
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              _getUserRole(user.uid);
            }
          });
        }

        // Show loading while fetching role
        if (_isLoadingRole || (_cachedUid != user.uid)) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        // Show error if role fetch failed
        if (_roleError != null) {
          return Scaffold(
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Padding(
                    padding: EdgeInsets.all(20.0),
                    child: Text(
                      "Error de connexió amb la base de dades",
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16),
                    ),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: () {
                      setState(() {
                        _cachedRole = null;
                        _roleError = null;
                      });
                      _getUserRole(user.uid);
                    },
                    child: const Text("Tornar a intentar"),
                  ),
                  const SizedBox(height: 10),
                  TextButton(
                    onPressed: () async {
                      await FirebaseAuth.instance.signOut();
                    },
                    child: const Text("Tancar sessió"),
                  ),
                ],
              ),
            ),
          );
        }

        // Navigate based on cached role
        switch (_cachedRole) {
          case "client":
            return const ClientHomeView();
          case "comerc":
            return const ComercHomeView();
          case "associacio":
            return const AssociacioHomeView();
          case "admin":
            return const AdminHomeView();
          default:
            return Scaffold(
              body: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Padding(
                      padding: EdgeInsets.all(20.0),
                      child: Text(
                        "Error: No s'ha pogut determinar el rol de l'usuari.",
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 16),
                      ),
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
  }
}
