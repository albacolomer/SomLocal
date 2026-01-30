import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:somlocal/utils/colors.dart';
import 'package:somlocal/utils/constants.dart';
import 'package:somlocal/services/adhesion_service.dart';
import 'package:somlocal/models/adhesion.dart';
import 'package:somlocal/views/associacio/screens/associacio_public_profile_screen.dart';
import 'package:intl/intl.dart';

class ComercMyAssociationsScreen extends StatefulWidget {
  final bool openPendingDialog;

  const ComercMyAssociationsScreen({
    super.key,
    this.openPendingDialog = false,
  });

  @override
  State<ComercMyAssociationsScreen> createState() =>
      _ComercMyAssociationsScreenState();
}

class _ComercMyAssociationsScreenState
    extends State<ComercMyAssociationsScreen> {
  final AdhesionService _adhesionService = AdhesionService();

  List<Adhesion> _approvedAdhesions = [];
  List<Adhesion> _pendingRequests = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();

    // Obrir popup automàticament si s'ha sol·licitat
    if (widget.openPendingDialog) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_pendingRequests.isNotEmpty) {
          _showPendingRequestsDialog();
        }
      });
    }
  }

  Future<void> _loadData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() => _loading = false);
      return;
    }

    try {
      final approved =
          await _adhesionService.getComercioApprovedAdhesions(user.uid);
      final pending =
          await _adhesionService.getComercioPendingRequests(user.uid);

      if (mounted) {
        setState(() {
          _approvedAdhesions = approved;
          _pendingRequests = pending;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  void _showPendingRequestsDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.background,
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Sol·licituds pendents'),
            Text(
              '(${_pendingRequests.length})',
              style: const TextStyle(
                fontSize: 18,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: _pendingRequests.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(20),
                  child: Text(
                    'No hi ha sol·licituds pendents',
                    textAlign: TextAlign.center,
                  ),
                )
              : ListView.builder(
                  shrinkWrap: true,
                  itemCount: _pendingRequests.length,
                  itemBuilder: (context, index) {
                    final request = _pendingRequests[index];
                    return _buildPendingRequestCard(request);
                  },
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            style: TextButton.styleFrom(foregroundColor: AppColors.primary),
            child: const Text('Tancar'),
          ),
        ],
      ),
    );
  }

  Widget _buildPendingRequestCard(Adhesion request) {
    final dateFormat = DateFormat('dd/MM/yyyy');

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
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
                    image: request.associacioLogoUrl != null
                        ? DecorationImage(
                            image: NetworkImage(request.associacioLogoUrl!),
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                  child: request.associacioLogoUrl == null
                      ? Icon(
                          Icons.business,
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
                        request.associacioNom,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        request.associacioMunicipi,
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColors.textPrimary.withValues(alpha: 0.7),
                        ),
                      ),
                      Text(
                        'Sol·licitat: ${dateFormat.format(request.requestDate)}',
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
                    onPressed: () => _acceptRequest(request),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.white,
                    ),
                    child: const Text('Acceptar'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _declineRequest(request),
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
    );
  }

  Future<void> _acceptRequest(Adhesion request) async {
    try {
      await _adhesionService.approveAdhesion(request.id);

      if (mounted) {
        Navigator.pop(context); // Close dialog
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Sol·licitud acceptada'),
            backgroundColor: AppColors.primary,
          ),
        );
        _loadData(); // Reload
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _declineRequest(Adhesion request) async {
    try {
      await _adhesionService.rejectAdhesion(request.id);

      if (mounted) {
        Navigator.pop(context); // Close dialog
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Sol·licitud rebutjada'),
            backgroundColor: AppColors.error,
          ),
        );
        _loadData(); // Reload
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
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
          'LES MEVES ASSOCIACIONS',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          const SizedBox(height: AppConstants.paddingMedium),

          // SOLICITUDS button
          Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: AppConstants.paddingLarge),
            child: GestureDetector(
              onTap: _showPendingRequestsDialog,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppConstants.paddingLarge,
                  vertical: 18,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius:
                      BorderRadius.circular(AppConstants.borderRadiusMedium),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'SOLICITUDS',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: AppColors.white,
                      ),
                    ),
                    Row(
                      children: [
                        if (_pendingRequests.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.white,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '${_pendingRequests.length}',
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        const SizedBox(width: 8),
                        const Icon(
                          Icons.arrow_forward_ios,
                          size: 18,
                          color: AppColors.white,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(height: AppConstants.paddingLarge),

          // Approved associations list
          Expanded(
            child: _loading
                ? const Center(
                    child:
                        CircularProgressIndicator(color: AppColors.primary),
                  )
                : _approvedAdhesions.isEmpty
                    ? _buildEmptyState()
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppConstants.paddingMedium,
                        ),
                        itemCount: _approvedAdhesions.length,
                        itemBuilder: (context, index) {
                          final adhesion = _approvedAdhesions[index];
                          return _buildAssociacioCard(adhesion);
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildAssociacioCard(Adhesion adhesion) {
    return Card(
      margin: const EdgeInsets.symmetric(
        horizontal: AppConstants.paddingMedium,
        vertical: AppConstants.paddingSmall,
      ),
      elevation: 4,
      shadowColor: Colors.black.withValues(alpha: 0.3),
      color: AppColors.background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
      ),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AssociacioPublicProfileScreen(
                associacioId: adhesion.associacioId,
              ),
            ),
          );
        },
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.paddingMedium),
          child: Row(
          children: [
            // Logo
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius:
                    BorderRadius.circular(AppConstants.borderRadiusSmall),
                image: adhesion.associacioLogoUrl != null
                    ? DecorationImage(
                        image: NetworkImage(adhesion.associacioLogoUrl!),
                        fit: BoxFit.cover,
                      )
                    : null,
              ),
              child: adhesion.associacioLogoUrl == null
                  ? Icon(
                      Icons.business,
                      size: 40,
                      color: AppColors.primary.withValues(alpha: 0.5),
                    )
                  : null,
            ),

            const SizedBox(width: AppConstants.paddingMedium),

            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    adhesion.associacioNom,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on,
                        size: 14,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          adhesion.associacioMunicipi,
                          style: TextStyle(
                            fontSize: 14,
                            color: AppColors.textPrimary.withValues(alpha: 0.7),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'Adherit',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Botó desadherir
            IconButton(
              icon: const Icon(Icons.link_off, size: 20),
              color: AppColors.error,
              onPressed: () => _showDeleteConfirmationDialog(adhesion),
              tooltip: 'Desadherir',
            ),

            Icon(
              Icons.arrow_forward_ios,
              size: 16,
              color: AppColors.textPrimary.withValues(alpha: 0.5),
            ),
          ],
        ),
      ),
      ),
    );
  }

  Future<void> _showDeleteConfirmationDialog(Adhesion adhesion) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.background,
        title: const Text('Desadherir-se'),
        content: Text(
          'Estàs segur que vols desadherir-te de ${adhesion.associacioNom}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel·lar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Desadherir'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _deleteAdhesion(adhesion);
    }
  }

  Future<void> _deleteAdhesion(Adhesion adhesion) async {
    try {
      await _adhesionService.deleteAdhesion(adhesion.id);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Adhesió eliminada correctament'),
            backgroundColor: AppColors.primary,
          ),
        );

        // Recarregar dades
        _loadData();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error eliminant adhesió: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.paddingLarge),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.link_off,
              size: 80,
              color: AppColors.primary.withValues(alpha: 0.3),
            ),
            const SizedBox(height: 24),
            const Text(
              'Encara no tens cap associació adherida',
              style: TextStyle(
                fontSize: 18,
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
