import 'package:flutter/material.dart';
import 'package:somlocal/utils/colors.dart';

class DeleteConfirmationDialog {
  static Future<bool?> show(
    BuildContext context,
    String userName,
  ) async {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.background,
        title: const Text(
          'Eliminar usuari',
          style: TextStyle(color: AppColors.primary),
        ),
        content: Text(
          'Estàs segur que vols eliminar "$userName"?\n\n'
          'Aquesta acció no es pot desfer i eliminarà totes les dades relacionades.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(
              'Cancel·lar',
              style: TextStyle(color: AppColors.primary),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
  }
}
