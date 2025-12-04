import 'package:flutter/material.dart';
import 'package:somlocal/utils/colors.dart';
import 'package:somlocal/utils/styles.dart';
import 'package:somlocal/utils/constants.dart';
import 'package:somlocal/views/auth/register_comerc_step2_view.dart';

class RegisterComercView extends StatefulWidget {
  const RegisterComercView({super.key});

  @override
  State<RegisterComercView> createState() => _RegisterComercViewState();
}

class _RegisterComercViewState extends State<RegisterComercView> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _nomCtrl = TextEditingController();
  final TextEditingController _emailCtrl = TextEditingController();
  final TextEditingController _passwordCtrl = TextEditingController();
  final TextEditingController _confirmCtrl = TextEditingController();

  String categoriaSeleccionada = "General";
  final List<String> categories = [
    "General",
    "Moda",
    "Hostaleria",
    "Alimentació",
    "Salut i bellesa",
    "Tecnologia",
    "Serveis",
    "Esport",
    "Altres"
  ];

  void _continue() {
    if (!_formKey.currentState!.validate()) return;

    // Navegar a la segunda pantalla pasando los datos
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => RegisterComercStep2View(
          nom: _nomCtrl.text.trim(),
          email: _emailCtrl.text.trim(),
          password: _passwordCtrl.text.trim(),
          categoria: categoriaSeleccionada,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppConstants.paddingLarge),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 20),

                // Botón "enrere" (atrás)
                Align(
                  alignment: Alignment.centerLeft,
                  child: GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Icon(Icons.arrow_back_ios, size: 16),
                        SizedBox(width: 4),
                        Text("enrere", style: AppTextStyles.link),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 40),

                // Título
                const Center(
                  child: Text("REGISTRE", style: AppTextStyles.title),
                ),

                const SizedBox(height: 40),

                // Nom del comerç
                TextFormField(
                  controller: _nomCtrl,
                  decoration: AppDecorations.inputDecoration("Nom del comerç"),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return "Camp obligatori";
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 16),

                // Correu electrònic
                TextFormField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: AppDecorations.inputDecoration("Correu electrònic"),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return "Camp obligatori";
                    }
                    if (!value.contains('@')) {
                      return "Correu electrònic no vàlid";
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 16),

                // Dropdown Categoria
                DropdownButtonFormField<String>(
                  value: categoriaSeleccionada,
                  items: categories
                      .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                      .toList(),
                  onChanged: (v) => setState(() => categoriaSeleccionada = v!),
                  decoration: AppDecorations.inputDecoration("Categoria"),
                ),

                const SizedBox(height: 16),

                // Contrasenya
                TextFormField(
                  controller: _passwordCtrl,
                  obscureText: true,
                  decoration: AppDecorations.inputDecoration("Contrasenya"),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return "Camp obligatori";
                    }
                    if (value.length < 6) {
                      return "Mínim 6 caràcters";
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 16),

                // Confirmació contrasenya
                TextFormField(
                  controller: _confirmCtrl,
                  obscureText: true,
                  decoration:
                      AppDecorations.inputDecoration("Confirmació contrasenya"),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return "Camp obligatori";
                    }
                    if (value != _passwordCtrl.text) {
                      return "Les contrasenyes no coincideixen";
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 40),

                // Botón Següent
                ElevatedButton(
                  style: AppDecorations.primaryButtonStyle,
                  onPressed: _continue,
                  child: const Text("Següent", style: AppTextStyles.buttonText),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
