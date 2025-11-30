import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  bool loading = false;
  String? errorMessage;

  Future<void> login() async {
    setState(() {
      loading = true;
      errorMessage = null;
    });

    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
      );

      /// 🔥 aquí després redirigirem segons rol del Firestore
      print("Login correcte");
    } catch (e) {
      setState(() => errorMessage = e.toString());
    }

    setState(() => loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF9F6), // fons suau
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [

              /// LOGO
              Image.asset("assets/logo.png", width: 120),

              /*const SizedBox(height: 20),
              const Text(
                "SomLocal",
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2F2F2F),
                ),
              ),*/

              const SizedBox(height: 40),

              /// --- Email input ---
              TextField(
                controller: emailController,
                decoration: const InputDecoration(
                  labelText: "Correu electrònic",
                  border: OutlineInputBorder(),
                ),
              ),

              const SizedBox(height: 12),

              /// --- Password input ---
              TextField(
                controller: passwordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: "Contrasenya",
                  border: OutlineInputBorder(),
                ),
              ),

              const SizedBox(height: 18),

              /// ERROR
              if (errorMessage != null)
                Text(errorMessage!, style: const TextStyle(color: Colors.red)),

              const SizedBox(height: 18),

              /// --- BOTÓ LOGIN ---
              SizedBox(
                width: double.infinity,
                height: 45,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4C6B30),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: loading ? null : login,
                  child: loading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text("Iniciar sessió"),
                ),
              ),

              const SizedBox(height: 12),

              /// Botó per anar al registre
              TextButton(
                onPressed: () {
                  /// després el connectarem al selector de ROL
                },
                child: const Text("Crear un compte"),
              )
            ],
          ),
        ),
      ),
    );
  }
}
