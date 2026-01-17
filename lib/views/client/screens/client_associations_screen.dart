import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:somlocal/utils/colors.dart';
import 'package:somlocal/utils/constants.dart';
import 'package:somlocal/views/associacio/screens/associacio_public_profile_screen.dart';

class ClientAssociationsScreen extends StatefulWidget {
  const ClientAssociationsScreen({super.key});

  @override
  State<ClientAssociationsScreen> createState() =>
      _ClientAssociationsScreenState();
}

class _ClientAssociationsScreenState extends State<ClientAssociationsScreen> {
  List<Map<String, dynamic>> _allAssociacions = [];
  List<Map<String, dynamic>> _filteredAssociacions = [];
  bool _loading = true;
  String _searchQuery = '';
  String? _selectedCategory;
  String? _selectedMunicipi;

  // Categories matching association categories
  final List<String> _categories = [
    'General',
    'Moda',
    'Hostaleria',
    'Alimentació',
    'Salut i bellesa',
    'Tecnologia',
    'Serveis',
    'Esport',
    'Altres',
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final snapshot =
          await FirebaseFirestore.instance.collection('associacions').get();

      if (mounted) {
        setState(() {
          _allAssociacions = snapshot.docs
              .map((doc) => {
                    'id': doc.id,
                    ...doc.data(),
                  })
              .toList();
          _filteredAssociacions = _allAssociacions;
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
        // Search filter
        final matchesSearch = _searchQuery.isEmpty ||
            (assoc['nom'] as String?)
                    ?.toLowerCase()
                    .contains(_searchQuery.toLowerCase()) ==
                true;

        // Category filter
        final matchesCategory =
            _selectedCategory == null || assoc['categoria'] == _selectedCategory;

        // Municipality filter
        final matchesMunicipi =
            _selectedMunicipi == null || assoc['municipi'] == _selectedMunicipi;

        return matchesSearch && matchesCategory && matchesMunicipi;
      }).toList();
    });
  }

  void _clearAllFilters() {
    setState(() {
      _selectedCategory = null;
      _selectedMunicipi = null;
    });
    _filterAssociacions();
  }

  void _showCategoryFilter() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.background,
        title: const Text(
          'Filtrar per sector',
          style: TextStyle(color: AppColors.primary),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildCategoryOption(null, 'Tots els sectors'),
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
        _filterAssociacions();
        Navigator.pop(context);
      },
    );
  }

  void _showMunicipiFilter() {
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
              blurRadius: 4,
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

  Widget _buildAssociacioCard(Map<String, dynamic> associacio) {
    final logoUrl = associacio['logo_url'] as String?;
    final nom = associacio['nom'] as String? ?? 'Sense nom';
    final categoria = associacio['categoria'] as String? ?? 'Sense categoria';
    final municipi = associacio['municipi'] as String? ?? '';
    final associacioId = associacio['id'] as String;

    return Card(
      margin: const EdgeInsets.symmetric(
        horizontal: AppConstants.paddingMedium,
        vertical: 6,
      ),
      elevation: 2,
      color: AppColors.background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
      ),
      child: InkWell(
        onTap: () => _navigateToPublicProfile(associacioId),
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
                  borderRadius: BorderRadius.circular(8),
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
              // Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      nom,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(
                          Icons.category,
                          size: 14,
                          color: AppColors.textPrimary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Sector: $categoria',
                          style: TextStyle(
                            fontSize: 14,
                            color: AppColors.textPrimary.withValues(alpha: 0.7),
                          ),
                        ),
                      ],
                    ),
                    if (municipi.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on,
                            size: 14,
                            color: AppColors.textPrimary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            municipi,
                            style: TextStyle(
                              fontSize: 14,
                              color:
                                  AppColors.textPrimary.withValues(alpha: 0.7),
                            ),
                          ),
                        ],
                      ),
                    ],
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

  void _navigateToPublicProfile(String associacioId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AssociacioPublicProfileScreen(
          associacioId: associacioId,
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    final hasActiveFilters =
        _searchQuery.isNotEmpty || _selectedCategory != null || _selectedMunicipi != null;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.paddingLarge * 2),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              hasActiveFilters ? Icons.search_off : Icons.business_outlined,
              size: 80,
              color: AppColors.textPrimary.withValues(alpha: 0.3),
            ),
            const SizedBox(height: AppConstants.paddingMedium),
            Text(
              hasActiveFilters
                  ? 'No s\'han trobat associacions amb els filtres aplicats'
                  : 'No hi ha associacions disponibles',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: AppColors.textPrimary.withValues(alpha: 0.6),
              ),
            ),
          ],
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
          // Search bar
          Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: AppConstants.paddingLarge),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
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
          // Filter chips
          SizedBox(
            height: 40,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                  horizontal: AppConstants.paddingLarge),
              child: Row(
                children: [
                  _buildFilterChip(
                    'Tots',
                    _selectedCategory == null && _selectedMunicipi == null,
                    _clearAllFilters,
                  ),
                  const SizedBox(width: 8),
                  _buildFilterChip(
                    'Sector',
                    _selectedCategory != null,
                    _showCategoryFilter,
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
          // List
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _filteredAssociacions.isEmpty
                    ? _buildEmptyState()
                    : ListView.builder(
                        itemCount: _filteredAssociacions.length,
                        itemBuilder: (context, index) {
                          return _buildAssociacioCard(
                              _filteredAssociacions[index]);
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
