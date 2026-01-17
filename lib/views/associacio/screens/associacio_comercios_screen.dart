import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:somlocal/utils/colors.dart';
import 'package:somlocal/utils/constants.dart';
import 'package:somlocal/services/adhesion_service.dart';
import 'package:somlocal/views/associacio/screens/associacio_my_comercios_screen.dart';
import 'package:somlocal/views/comerç/screens/comerc_public_profile_screen.dart';
import 'package:somlocal/views/comerç/widgets/comerc_menu_button.dart';
import 'package:somlocal/widgets/adhesion_request_dialog.dart';

class AssociacioComerciosScreen extends StatefulWidget {
  final bool showBackButton;

  const AssociacioComerciosScreen({
    super.key,
    this.showBackButton = false,
  });

  @override
  State<AssociacioComerciosScreen> createState() =>
      _AssociacioComerciosScreenState();
}

class _AssociacioComerciosScreenState extends State<AssociacioComerciosScreen> {
  final AdhesionService _adhesionService = AdhesionService();

  List<Map<String, dynamic>> _allComercios = [];
  List<Map<String, dynamic>> _filteredComercios = [];
  Map<String, String> _adhesionStatuses = {}; // Mapa d'estats d'adhesió
  bool _loading = true;
  String _searchQuery = '';
  String? _selectedCategory;

  // Categories matching category_selector.dart
  final List<String> _categories = [
    'Alimentació',
    'Roba',
    'Tecnologia',
    'Restaurants',
    'Serveis',
    'Salut',
    'Bellesa',
    'Esports',
    'General',
  ];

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
      // 1. Get ONLY approved commerce IDs (filter out from main list)
      final approvedComercioIds =
          await _adhesionService.getAssociacioApprovedComercioIds(user.uid);

      // 2. Get ALL commerce IDs with any adhesion (to check status)
      final allAdhesionComercioIds =
          await _adhesionService.getAssociacioComercioIds(user.uid);

      // 3. Get all commerces from Firestore
      final snapshot =
          await FirebaseFirestore.instance.collection('comercos').get();

      // 4. Filter out ONLY approved commerces
      final comercios = snapshot.docs
          .where((doc) => !approvedComercioIds.contains(doc.id))
          .map((doc) => {'id': doc.id, ...doc.data()})
          .toList();

      // 5. Load adhesion statuses for commerces with pending/rejected status
      final Map<String, String> statuses = {};
      for (final comercioId in allAdhesionComercioIds) {
        final status =
            await _adhesionService.getAdhesionStatus(comercioId, user.uid);
        if (status != null) {
          statuses[comercioId] = status;
        }
      }

      if (mounted) {
        setState(() {
          _allComercios = comercios;
          _filteredComercios = comercios;
          _adhesionStatuses = statuses;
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

  void _filterComercios() {
    setState(() {
      _filteredComercios = _allComercios.where((comerc) {
        final matchesSearch = _searchQuery.isEmpty ||
            comerc['nom']
                .toString()
                .toLowerCase()
                .contains(_searchQuery.toLowerCase());
        final matchesCategory = _selectedCategory == null ||
            comerc['categoria'] == _selectedCategory;
        return matchesSearch && matchesCategory;
      }).toList();
    });
  }

  Future<void> _requestAdhesion(Map<String, dynamic> comercioData) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      // Get association data
      final associacioDoc = await FirebaseFirestore.instance
          .collection('associacions')
          .doc(user.uid)
          .get();

      if (!associacioDoc.exists) {
        throw Exception('Dades de l\'associació no trobades');
      }

      final associacioData = associacioDoc.data()!;

      await _adhesionService.requestAdhesionFromAssociacio(
        user.uid,
        associacioData,
        comercioData['id'],
        comercioData,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Sol·licitud enviada correctament'),
            backgroundColor: AppColors.primary,
          ),
        );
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

  void _showCategoryFilter() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.background,
        title: const Text(
          'Filtrar per categoria',
          style: TextStyle(color: AppColors.primary),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildCategoryOption(null, 'Totes les categories'),
              const Divider(),
              ..._categories.map((c) => _buildCategoryOption(c, c)),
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

  Widget _buildCategoryOption(String? category, String label) {
    final isSelected = _selectedCategory == category;
    return ListTile(
      title: Text(label),
      trailing: isSelected
          ? const Icon(Icons.check, color: AppColors.primary)
          : null,
      onTap: () {
        setState(() {
          _selectedCategory = category;
        });
        _filterComercios();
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
          'COMERÇOS',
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

          Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: AppConstants.paddingLarge),
            child: ComercMenuButton(
              text: 'ELS MEUS COMERÇOS',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const AssociacioMyComerciosScreen(),
                  ),
                ).then((_) => _loadData());
              },
            ),
          ),

          const SizedBox(height: AppConstants.paddingMedium),

          Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: AppConstants.paddingLarge),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildFilterChip('Filtres', false, () {}),
                  const SizedBox(width: 8),
                  _buildFilterChip(
                    'Categories',
                    _selectedCategory != null,
                    _showCategoryFilter,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: AppConstants.paddingMedium),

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
                  hintText: 'Cercar comerç...',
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
                  _filterComercios();
                },
              ),
            ),
          ),

          const SizedBox(height: AppConstants.paddingMedium),

          Expanded(
            child: _loading
                ? const Center(
                    child:
                        CircularProgressIndicator(color: AppColors.primary),
                  )
                : _filteredComercios.isEmpty
                    ? _buildEmptyState()
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppConstants.paddingMedium,
                        ),
                        itemCount: _filteredComercios.length,
                        itemBuilder: (context, index) {
                          final comercio = _filteredComercios[index];
                          return _buildComercioCard(comercio);
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildComercioCard(Map<String, dynamic> comercio) {
    final logoUrl = comercio['logo_url'] as String?;
    final nom = comercio['nom'] as String? ?? 'Sense nom';
    final adreca = comercio['adreca'] as String? ?? '';
    final comercioId = comercio['id'] as String;
    final adhesionStatus = _adhesionStatuses[comercioId];

    // Determinar text i estat del botó
    String buttonText;
    bool buttonEnabled;
    Color buttonColor;
    VoidCallback? onPressed;

    if (adhesionStatus == null || adhesionStatus == 'rejected') {
      buttonText = 'Sol·licitar\nadhesió';
      buttonEnabled = true;
      buttonColor = AppColors.primary;
      onPressed = () => _requestAdhesion(comercio);
    } else if (adhesionStatus == 'pending_from_associacio') {
      buttonText = 'Sol·licitud\nenviada';
      buttonEnabled = false;
      buttonColor = AppColors.widgetSecondary;
      onPressed = null;
    } else if (adhesionStatus == 'pending_from_comerc') {
      buttonText = 'Gestionar\nsol·licitud';
      buttonEnabled = true;
      buttonColor = Colors.green.withValues(alpha: 0.5);
      onPressed = () => _showAdhesionDialog(comercioId);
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
        onTap: () => _navigateToPublicProfile(comercioId),
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.paddingMedium),
          child: Row(
            children: [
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
                        Icons.store,
                        size: 40,
                        color: AppColors.primary.withValues(alpha: 0.5),
                      )
                    : null,
              ),

              const SizedBox(width: AppConstants.paddingMedium),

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
                            adreca,
                            style: TextStyle(
                              fontSize: 14,
                              color:
                                  AppColors.textPrimary.withValues(alpha: 0.7),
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

  void _navigateToPublicProfile(String comercioId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ComercPublicProfileScreen(
          comercioId: comercioId,
          isFromAssociacio: true,
        ),
      ),
    ).then((_) => _loadData());
  }

  void _navigateToMyComercios() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const AssociacioMyComerciosScreen(
          openPendingDialog: true,
        ),
      ),
    ).then((_) => _loadData());
  }

  Future<void> _showAdhesionDialog(String comercioId) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final adhesion = await _adhesionService.getAdhesion(
        comercioId,
        user.uid,
      );

      if (adhesion == null || !mounted) return;

      await AdhesionRequestDialog.show(
        context,
        adhesion,
        () => _loadData(),
        isComercioView: false,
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
              _searchQuery.isEmpty && _selectedCategory == null
                  ? 'No hi ha comerços disponibles'
                  : 'No s\'han trobat comerços',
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
