import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:somlocal/views/auth/auth_wrapper.dart';
import 'package:somlocal/utils/colors.dart';
import 'package:somlocal/utils/styles.dart';
import 'package:somlocal/utils/constants.dart';
import 'package:somlocal/widgets/common/app_logo.dart';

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
      ).timeout(const Duration(seconds: 15));

      // Navegar de vuelta a AuthWrapper que detectará el estado de auth
      // y mostrará la pantalla correspondiente según el rol
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => const AuthWrapper()),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          // Provide user-friendly error messages
          if (e.toString().contains('user-not-found')) {
            errorMessage = 'No existeix cap compte amb aquest correu electrònic';
          } else if (e.toString().contains('wrong-password')) {
            errorMessage = 'Contrasenya incorrecta';
          } else if (e.toString().contains('invalid-email')) {
            errorMessage = 'Correu electrònic no vàlid';
          } else if (e.toString().contains('network-request-failed')) {
            errorMessage = 'Error de connexió. Comprova la teva connexió a internet';
          } else if (e.toString().contains('too-many-requests')) {
            errorMessage = 'Massa intents. Torna-ho a provar més tard';
          } else {
            errorMessage = 'Error d\'inici de sessió. Torna-ho a provar';
          }
          loading = false;
        });
      }
    } finally {
      // Ensure loading is always reset
      if (mounted) {
        setState(() {
          loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.paddingLarge),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              /// LOGO
              const AppLogo(width: 300),

              const SizedBox(height: 40),

              /// --- Email input ---
              TextField(
                controller: emailController,
                decoration: AppDecorations.inputDecoration("Correu electrònic"),
              ),

              const SizedBox(height: 12),

              /// --- Password input ---
              TextField(
                controller: passwordController,
                obscureText: true,
                decoration: AppDecorations.inputDecoration("Contrasenya"),
              ),

              const SizedBox(height: 18),

              /// ERROR
              if (errorMessage != null)
                Text(errorMessage!, style: AppTextStyles.error),

              const SizedBox(height: 18),

              /// --- BOTÓ LOGIN ---
              ElevatedButton(
                style: AppDecorations.primaryButtonStyle,
                onPressed: loading ? null : login,
                child: loading
                    ? const CircularProgressIndicator(color: AppColors.white)
                    : const Text("Inicia sessió", style: AppTextStyles.buttonText),
              ),

              const SizedBox(height: 12),

              /// Link de registro
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text("Encara no tens compte? ", style: AppTextStyles.link),
                  GestureDetector(
                    onTap: () {
                      Navigator.pushNamed(context, "/register_role");
                    },
                    child: const Text("REGISTRA'T", style: AppTextStyles.linkBold,),
                  ),
                ],
              )
            ],
          ),
        ),
      ),
    );
  }
}
