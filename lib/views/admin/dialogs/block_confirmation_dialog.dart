import 'package:flutter/material.dart';

class BlockConfirmationDialog {
  static Future<bool?> show(
    BuildContext context,
    String userName,
    bool isCurrentlyBlocked,
  ) async {
    final action = isCurrentlyBlocked ? 'desbloquejar' : 'bloquejar';
    final actionCapital = isCurrentlyBlocked ? 'Desbloquejar' : 'Bloquejar';
    final description = isCurrentlyBlocked
        ? 'Aquest usuari podrà tornar a accedir a l\'aplicació.'
        : 'Aquest usuari no podrà accedir a l\'aplicació fins que el desbloquegis.';

    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('$actionCapital usuari'),
        content: Text(
          'Estàs segur que vols $action "$userName"?\n\n'
          '$description',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel·lar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
              foregroundColor: isCurrentlyBlocked ? Colors.green : Colors.orange,
            ),
            child: Text(actionCapital),
          ),
        ],
      ),
    );
  }
}
