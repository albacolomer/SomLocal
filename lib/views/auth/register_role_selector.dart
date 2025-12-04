import 'package:flutter/material.dart';
import 'package:somlocal/utils/colors.dart';
import 'package:somlocal/utils/styles.dart';
import 'package:somlocal/utils/constants.dart';

class RegisterRoleSelector extends StatefulWidget {
  const RegisterRoleSelector({super.key});

  @override
  State<RegisterRoleSelector> createState() => _RegisterRoleSelectorState();
}

class _RegisterRoleSelectorState extends State<RegisterRoleSelector> {
  String? selectedRole;

  void _continue() {
    if (selectedRole == null) return;

    String destination;
    switch (selectedRole) {
      case 'client':
        destination = '/register_client';
        break;
      case 'comerc':
        destination = '/register_comerc';
        break;
      case 'associacio':
        destination = '/register_associacio';
        break;
      default:
        return;
    }

    Navigator.pushNamed(context, destination);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.paddingLarge),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Título
              const Text(
                "REGISTRE",
                style: AppTextStyles.title,
              ),

              const SizedBox(height: AppConstants.paddingLarge),

              // Subtítulo
              const Text(
                "Selecciona el teu rol per continuar:",
                style: AppTextStyles.inputLabel,
              ),

              const SizedBox(height: AppConstants.paddingXLarge),

              // Radio buttons
              _buildRadioOption('client', 'Client'),
              _buildRadioOption('comerc', 'Comerç'),
              _buildRadioOption('associacio', 'Associació'),

              const SizedBox(height: AppConstants.paddingXLarge),

              // Botón Següent
              ElevatedButton(
                style: AppDecorations.primaryButtonStyle,
                onPressed: selectedRole != null ? _continue : null,
                child: const Text("Següent", style: AppTextStyles.buttonText),
              ),

              const SizedBox(height: AppConstants.paddingLarge),

              // Link de login
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text("Ja tens un compte? ", style: AppTextStyles.link),
                  GestureDetector(
                    onTap: () {
                      Navigator.pop(context);
                    },
                    child: const Text("INICIA SESSIÓ", style: AppTextStyles.linkBold),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRadioOption(String value, String label) {
    return RadioListTile<String>(
      value: value,
      groupValue: selectedRole,
      onChanged: (String? newValue) {
        setState(() {
          selectedRole = newValue;
        });
      },
      title: Text(label, style: AppTextStyles.inputLabel),
      activeColor: AppColors.primary,
      contentPadding: EdgeInsets.zero,
    );
  }
}
