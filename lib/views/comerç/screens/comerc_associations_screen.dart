import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:somlocal/utils/colors.dart';
import 'package:somlocal/utils/constants.dart';
import 'package:somlocal/services/adhesion_service.dart';
import 'package:somlocal/views/comerç/screens/comerc_my_associations_screen.dart';
import 'package:somlocal/views/associacio/screens/associacio_public_profile_screen.dart';
import 'package:somlocal/views/comerç/widgets/comerc_menu_button.dart';
import 'package:somlocal/widgets/adhesion_request_dialog.dart';

class ComercAssociationsScreen extends StatefulWidget {
  final bool showBackButton;

  const ComercAssociationsScreen({
    super.key,
    this.showBackButton = false,
  });

  @override
  State<ComercAssociationsScreen> createState() =>
      _ComercAssociationsScreenState();
}

class _ComercAssociationsScreenState extends State<ComercAssociationsScreen> {
  final AdhesionService _adhesionService = AdhesionService();

  List<Map<String, dynamic>> _allAssociacions = [];
  List<Map<String, dynamic>> _filteredAssociacions = [];
  Map<String, String> _adhesionStatuses = {}; // Mapa d'estats d'adhesió
  bool _loading = true;
  String _searchQuery = '';
  String? _selectedMunicipi;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() => _loading = false);
      return;
    }

    try {
      // 1. Get ONLY approved association IDs (filter out from main list)
      final approvedAssociacioIds =
          await _adhesionService.getComercioApprovedAssociacioIds(user.uid);

      // 2. Get ALL association IDs with any adhesion (to check status)
      final allAdhesionAssociacioIds =
          await _adhesionService.getComercioAssociacioIds(user.uid);

      // 3. Get all associations from Firestore
      final snapshot =
          await FirebaseFirestore.instance.collection('associacions').get();

      // 4. Filter out ONLY approved associations
      final associacions = snapshot.docs
          .where((doc) => !approvedAssociacioIds.contains(doc.id))
          .map((doc) => {'id': doc.id, ...doc.data()})
          .toList();

      // 5. Load adhesion statuses for associations with pending/rejected status
      final Map<String, String> statuses = {};
      for (final assocId in allAdhesionAssociacioIds) {
        final status =
            await _adhesionService.getAdhesionStatus(user.uid, assocId);
        if (status != null) {
          statuses[assocId] = status;
        }
      }

      if (mounted) {
        setState(() {
          _allAssociacions = associacions;
          _filteredAssociacions = associacions;
          _adhesionStatuses = statuses;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error carregant associacions: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  void _filterAssociacions() {
    setState(() {
      _filteredAssociacions = _allAssociacions.where((assoc) {
        final matchesSearch = _searchQuery.isEmpty ||
            assoc['nom']
                .toString()
                .toLowerCase()
                .contains(_searchQuery.toLowerCase());
        final matchesMunicipi = _selectedMunicipi == null ||
            assoc['municipi'] == _selectedMunicipi;
        return matchesSearch && matchesMunicipi;
      }).toList();
    });
  }

  Future<void> _requestAdhesion(Map<String, dynamic> associacioData) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      // Get commerce data
      final comercioDoc = await FirebaseFirestore.instance
          .collection('comercos')
          .doc(user.uid)
          .get();

      if (!comercioDoc.exists) {
        throw Exception('Dades del comerç no trobades');
      }

      final comercioData = comercioDoc.data()!;

      // Request adhesion
      await _adhesionService.requestAdhesionFromComerce(
        user.uid,
        comercioData,
        associacioData['id'],
        associacioData,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Sol·licitud enviada correctament'),
            backgroundColor: AppColors.primary,
          ),
        );

        // Reload to update button status (not to remove card)
        _loadData();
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

  void _showMunicipiFilter() {
    // Get unique municipis
    final municipis = _allAssociacions
        .map((a) => a['municipi'] as String?)
        .whereType<String>()
        .toSet()
        .toList()
      ..sort();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.background,
        title: const Text(
          'Filtrar per municipi',
          style: TextStyle(color: AppColors.primary),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildMunicipiOption(null, 'Tots els municipis'),
              const Divider(),
              ...municipis.map((m) => _buildMunicipiOption(m, m)),
            ],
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
      ),
    );
  }

  Widget _buildMunicipiOption(String? municipi, String label) {
    final isSelected = _selectedMunicipi == municipi;
    return ListTile(
      title: Text(label),
      trailing: isSelected
          ? const Icon(Icons.check, color: AppColors.primary)
          : null,
      onTap: () {
        setState(() {
          _selectedMunicipi = municipi;
        });
        _filterAssociacions();
        Navigator.pop(context);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: widget.showBackButton
            ? IconButton(
                icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
                onPressed: () => Navigator.pop(context),
              )
            : null,
        title: const Text(
          'ASSOCIACIONS',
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

          const SizedBox(height: AppConstants.paddingMedium),

          // "LES MEVES ASSOCIACIONS" button
          Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: AppConstants.paddingLarge),
            child: ComercMenuButton(
              text: 'LES MEVES ASSOCIACIONS',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ComercMyAssociationsScreen(),
                  ),
                ).then((_) => _loadData()); // Reload on return
              },
            ),
          ),

          const SizedBox(height: AppConstants.paddingMedium),

          // Filters
          Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: AppConstants.paddingLarge),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildFilterChip(
                    'Tots',
                    _selectedMunicipi == null,
                    () {
                      setState(() {
                        _selectedMunicipi = null;
                      });
                      _filterAssociacions();
                    },
                  ),
                  const SizedBox(width: 8),
                  _buildFilterChip(
                    'Municipis',
                    _selectedMunicipi != null,
                    _showMunicipiFilter,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: AppConstants.paddingMedium),

          // Search bar
          Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: AppConstants.paddingLarge),
            child: Container(
              decoration: BoxDecoration(
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: TextField(
                decoration: InputDecoration(
                  hintText: 'Cercar associació...',
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: AppColors.background,
                  border: OutlineInputBorder(
                    borderRadius:
                        BorderRadius.circular(AppConstants.borderRadiusMedium),
                    borderSide: BorderSide.none,
                  ),
                ),
                onChanged: (value) {
                  setState(() {
                    _searchQuery = value;
                  });
                  _filterAssociacions();
                },
              ),
            ),
          ),

          const SizedBox(height: AppConstants.paddingMedium),

          // List of non-adhered associations
          Expanded(
            child: _loading
                ? const Center(
                    child:
                        CircularProgressIndicator(color: AppColors.primary),
                  )
                : _filteredAssociacions.isEmpty
                    ? _buildEmptyState()
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppConstants.paddingMedium,
                        ),
                        itemCount: _filteredAssociacions.length,
                        itemBuilder: (context, index) {
                          final associacio = _filteredAssociacions[index];
                          return _buildAssociacioCard(associacio);
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildAssociacioCard(Map<String, dynamic> associacio) {
    final logoUrl = associacio['logo_url'] as String?;
    final nom = associacio['nom'] as String? ?? 'Sense nom';
    final categoria = associacio['categoria'] as String? ?? '';
    final municipi = associacio['municipi'] as String? ?? '';
    final assocId = associacio['id'] as String;
    final adhesionStatus = _adhesionStatuses[assocId];

    // Determinar text i estat del botó
    String buttonText;
    bool buttonEnabled;
    Color buttonColor;
    VoidCallback? onPressed;

    if (adhesionStatus == null || adhesionStatus == 'rejected') {
      buttonText = 'Sol·licitar\nadhesió';
      buttonEnabled = true;
      buttonColor = AppColors.primary;
      onPressed = () => _requestAdhesion(associacio);
    } else if (adhesionStatus == 'pending_from_comerc') {
      buttonText = 'Sol·licitud\nenviada';
      buttonEnabled = false;
      buttonColor = AppColors.widgetSecondary;
      onPressed = null;
    } else if (adhesionStatus == 'pending_from_associacio') {
      buttonText = 'Gestionar\nsol·licitud';
      buttonEnabled = true;
      buttonColor = Colors.green.withValues(alpha: 0.5);
      onPressed = () => _showAdhesionDialog(assocId);
    } else {
      // approved - no hauria d'aparèixer aquí
      buttonText = 'Adherit';
      buttonEnabled = false;
      buttonColor = AppColors.primary.withValues(alpha: 0.3);
      onPressed = null;
    }

    return Card(
      margin: const EdgeInsets.symmetric(
        horizontal: AppConstants.paddingMedium,
        vertical: AppConstants.paddingSmall,
      ),
      elevation: 4,
      shadowColor: Colors.black.withValues(alpha: 0.15),
      color: AppColors.background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
      ),
      child: InkWell(
        onTap: () => _navigateToPublicProfile(assocId),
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
                  image: logoUrl != null && logoUrl.isNotEmpty
                      ? DecorationImage(
                          image: NetworkImage(logoUrl),
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
                child: logoUrl == null || logoUrl.isEmpty
                    ? Icon(
                        Icons.business,
                        size: 40,
                        color: AppColors.primary.withValues(alpha: 0.5),
                      )
                    : null,
              ),

              const SizedBox(width: AppConstants.paddingMedium),

              // Name, categoria and municipi
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      nom,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    if (categoria.isNotEmpty)
                      Row(
                        children: [
                          const Icon(
                            Icons.category,
                            size: 14,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              'Sector: $categoria',
                              style: TextStyle(
                                fontSize: 14,
                                color: AppColors.textPrimary
                                    .withValues(alpha: 0.7),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    if (categoria.isNotEmpty && municipi.isNotEmpty)
                      const SizedBox(height: 2),
                    if (municipi.isNotEmpty)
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
                              municipi,
                              style: TextStyle(
                                fontSize: 14,
                                color: AppColors.textPrimary
                                    .withValues(alpha: 0.7),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),

              const SizedBox(width: 8),

              // Dynamic button based on status
              ElevatedButton(
                onPressed: buttonEnabled ? onPressed : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: buttonColor,
                  foregroundColor: buttonEnabled
                      ? AppColors.white
                      : AppColors.textPrimary.withValues(alpha: 0.5),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                ),
                child: Text(
                  buttonText,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _navigateToPublicProfile(String associacioId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AssociacioPublicProfileScreen(
          associacioId: associacioId,
        ),
      ),
    ).then((_) => _loadData());
  }

  void _navigateToMyAssociations() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const ComercMyAssociationsScreen(
          openPendingDialog: true,
        ),
      ),
    ).then((_) => _loadData());
  }

  Future<void> _showAdhesionDialog(String associacioId) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final adhesion = await _adhesionService.getAdhesion(
        user.uid,
        associacioId,
      );

      if (adhesion == null || !mounted) return;

      await AdhesionRequestDialog.show(
        context,
        adhesion,
        () => _loadData(),
      );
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

  Widget _buildFilterChip(String label, bool isSelected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : AppColors.background,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? AppColors.white : AppColors.textPrimary,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.paddingLarge),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.search_off,
              size: 80,
              color: AppColors.primary.withValues(alpha: 0.3),
            ),
            const SizedBox(height: 24),
            Text(
              _searchQuery.isEmpty && _selectedMunicipi == null
                  ? 'No hi ha associacions disponibles'
                  : 'No s\'han trobat associacions',
              style: const TextStyle(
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
