import 'package:flutter/material.dart';

class RegisterRoleSelector extends StatelessWidget {
  const RegisterRoleSelector({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF9F6),
      appBar: AppBar(
        title: const Text("Crear un compte"),
        backgroundColor: const Color(0xFF4C6B30),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [

            const SizedBox(height: 30),
            const Text(
              "Escull el teu tipus d'usuari",
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2F2F2F),
              ),
            ),

            const SizedBox(height: 40),

            /// --- CLIENT ---
            _roleButton(
              context,
              icon: Icons.person,
              title: "Client",
              color: Colors.green.shade600,
              destination: "/register_client",
            ),

            const SizedBox(height: 16),

            /// --- COMERÇ ---
            _roleButton(
              context,
              icon: Icons.store,
              title: "Comerç",
              color: Colors.orange.shade600,
              destination: "/register_comerc",
            ),

            const SizedBox(height: 16),

            /// --- ASSOCIACIÓ ---
            _roleButton(
              context,
              icon: Icons.groups_rounded,
              title: "Associació",
              color: Colors.blueGrey.shade700,
              destination: "/register_associacio",
            ),
          ],
        ),
      ),
    );
  }

  /// 🔥 Widget botó reutilitzable
  Widget _roleButton(
    BuildContext context, {
    required IconData icon,
    required String title,
    required Color color,
    required String destination,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 60,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
        onPressed: () => Navigator.pushNamed(context, destination),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 26, color: Colors.white),
            const SizedBox(width: 12),
            Text(
              title,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            )
          ],
        ),
      ),
    );
  }
}
