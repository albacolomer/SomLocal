import 'package:flutter/material.dart';
import 'package:somlocal/utils/colors.dart';
import 'package:somlocal/utils/constants.dart';
import 'package:somlocal/services/adhesion_service.dart';
import 'package:somlocal/models/adhesion.dart';
import 'package:somlocal/views/comerç/screens/comerc_public_profile_screen.dart';

class AssociacioLinkedComerciosScreen extends StatefulWidget {
  final String associacioId;

  const AssociacioLinkedComerciosScreen({
    super.key,
    required this.associacioId,
  });

  @override
  State<AssociacioLinkedComerciosScreen> createState() =>
      _AssociacioLinkedComerciosScreenState();
}

class _AssociacioLinkedComerciosScreenState
    extends State<AssociacioLinkedComerciosScreen> {
  final AdhesionService _adhesionService = AdhesionService();

  List<Adhesion> _linkedComercios = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final linkedComercios = await _adhesionService
          .getAssociacioApprovedAdhesions(widget.associacioId);

      if (mounted) {
        setState(() {
          _linkedComercios = linkedComercios;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error carregant comerços: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Widget _buildComercioCard(Adhesion adhesion) {
    return Card(
      margin: const EdgeInsets.only(bottom: AppConstants.paddingMedium),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
      ),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ComercPublicProfileScreen(
                comercioId: adhesion.comercioId,
                isFromAssociacio: true,
              ),
            ),
          );
        },
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.paddingMedium),
          child: Row(
            children: [
              // Logo del comercio
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                  image: adhesion.comercioLogoUrl != null
                      ? DecorationImage(
                          image: NetworkImage(adhesion.comercioLogoUrl!),
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
                child: adhesion.comercioLogoUrl == null
                    ? Icon(
                        Icons.store,
                        size: 30,
                        color: AppColors.primary.withValues(alpha: 0.5),
                      )
                    : null,
              ),

              const SizedBox(width: 16),

              // Nombre y categoría
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      adhesion.comercioNom,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      adhesion.comercioCategoria,
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.textPrimary.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
              ),

              const Icon(
                Icons.arrow_forward_ios,
                size: 16,
                color: AppColors.textPrimary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Comerços adherits',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(
                color: AppColors.primary,
              ),
            )
          : _linkedComercios.isEmpty
              ? const Center(
                  child: Text(
                    'No hi ha comerços adherits',
                    style: TextStyle(
                      fontSize: 16,
                      color: AppColors.textPrimary,
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.all(AppConstants.paddingLarge),
                  children: _linkedComercios
                      .map((adhesion) => _buildComercioCard(adhesion))
                      .toList(),
                ),
    );
  }
}
