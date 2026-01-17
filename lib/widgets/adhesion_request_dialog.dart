import 'package:flutter/material.dart';
import 'package:somlocal/models/adhesion.dart';
import 'package:somlocal/services/adhesion_service.dart';
import 'package:somlocal/utils/colors.dart';
import 'package:intl/intl.dart';

class AdhesionRequestDialog extends StatelessWidget {
  final Adhesion adhesion;
  final VoidCallback onActionCompleted;
  final bool isComercioView;  // true si es visualitza des del comerç, false des de l'associació

  const AdhesionRequestDialog({
    super.key,
    required this.adhesion,
    required this.onActionCompleted,
    this.isComercioView = true,
  });

  static Future<void> show(
    BuildContext context,
    Adhesion adhesion,
    VoidCallback onActionCompleted, {
    bool isComercioView = true,
  }) {
    return showDialog(
      context: context,
      builder: (context) => AdhesionRequestDialog(
        adhesion: adhesion,
        onActionCompleted: onActionCompleted,
        isComercioView: isComercioView,
      ),
    );
  }

  Future<void> _acceptRequest(BuildContext context) async {
    try {
      await AdhesionService().approveAdhesion(adhesion.id);

      if (context.mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Sol·licitud acceptada'),
            backgroundColor: AppColors.primary,
          ),
        );
        onActionCompleted();
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error acceptant sol·licitud: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _rejectRequest(BuildContext context) async {
    try {
      await AdhesionService().rejectAdhesion(adhesion.id);

      if (context.mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Sol·licitud rebutjada'),
            backgroundColor: AppColors.error,
          ),
        );
        onActionCompleted();
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error rebutjant sol·licitud: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('dd/MM/yyyy');

    return AlertDialog(
      backgroundColor: AppColors.background,
      title: const Text(
        'Sol·licitud d\'adhesió',
        style: TextStyle(
          color: AppColors.primary,
          fontWeight: FontWeight.bold,
        ),
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: Card(
          margin: EdgeInsets.zero,
          color: AppColors.background,
          elevation: 2,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    // Logo
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                        image: (isComercioView
                                ? adhesion.associacioLogoUrl
                                : adhesion.comercioLogoUrl) !=
                            null
                            ? DecorationImage(
                                image: NetworkImage(
                                  isComercioView
                                      ? adhesion.associacioLogoUrl!
                                      : adhesion.comercioLogoUrl!,
                                ),
                                fit: BoxFit.cover,
                              )
                            : null,
                      ),
                      child: (isComercioView
                                  ? adhesion.associacioLogoUrl
                                  : adhesion.comercioLogoUrl) ==
                              null
                          ? Icon(
                              isComercioView ? Icons.business : Icons.store,
                              color: AppColors.primary.withValues(alpha: 0.5),
                            )
                          : null,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isComercioView
                                ? adhesion.associacioNom
                                : adhesion.comercioNom,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: AppColors.primary,
                            ),
                          ),
                          Text(
                            isComercioView
                                ? adhesion.associacioMunicipi
                                : adhesion.comercioAdreca,
                            style: TextStyle(
                              fontSize: 14,
                              color: AppColors.textPrimary.withValues(alpha: 0.7),
                            ),
                          ),
                          Text(
                            'Sol·licitat: ${dateFormat.format(adhesion.requestDate)}',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textPrimary.withValues(alpha: 0.5),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => _acceptRequest(context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: AppColors.white,
                        ),
                        child: const Text('Acceptar'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => _rejectRequest(context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.error,
                          foregroundColor: AppColors.white,
                        ),
                        child: const Text('Rebutjar'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text(
            'Tancar',
            style: TextStyle(color: AppColors.primary),
          ),
        ),
      ],
    );
  }
}
