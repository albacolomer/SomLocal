import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:somlocal/utils/colors.dart';
import 'package:somlocal/utils/constants.dart';
import 'package:somlocal/views/client/widgets/comercio_card.dart';
import 'package:somlocal/views/comerç/screens/comerc_public_profile_screen.dart';
import 'package:somlocal/services/review_service.dart';

class ClientFavoritesScreen extends StatefulWidget {
  final VoidCallback? onNavigateToMap;

  const ClientFavoritesScreen({
    super.key,
    this.onNavigateToMap,
  });

  @override
  State<ClientFavoritesScreen> createState() => _ClientFavoritesScreenState();
}

class _ClientFavoritesScreenState extends State<ClientFavoritesScreen> {
  List<Map<String, dynamic>> _favoritesComercios = [];
  List<Map<String, dynamic>> _filteredFavorites = [];
  Set<String> _favoritoIds = {};
  bool _loading = true;
  String _searchQuery = '';
  String? _selectedCategory;

  @override
  void initState() {
    super.initState();
    _loadFavorites();
  }

  Future<void> _loadFavorites() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() => _loading = false);
      return;
    }

    try {
      // 1. Carregar IDs de favorits del client
      final clientDoc = await FirebaseFirestore.instance
          .collection('clients')
          .doc(user.uid)
          .get();

      if (!clientDoc.exists) {
        setState(() => _loading = false);
        return;
      }

      final favoritos =
          List<String>.from(clientDoc.data()?['favoritos'] ?? []);
      _favoritoIds = favoritos.toSet();

      if (favoritos.isEmpty) {
        setState(() {
          _favoritesComercios = [];
          _filteredFavorites = [];
          _loading = false;
        });
        return;
      }

      // 2. Carregar dades de cada comercio favorit (en ordre)
      final comerciosDocs = await Future.wait(
        favoritos.map(
          (id) =>
              FirebaseFirestore.instance.collection('comercos').doc(id).get(),
        ),
      );

      // 3. Construir llista mantenint l'ordre dels favorits
      final comerciosList = comerciosDocs
          .where((doc) => doc.exists)
          .map((doc) => {'id': doc.id, ...doc.data()!})
          .toList();

      // 4. Carregar stats de ressenyes per cada comerç
      for (var comercio in comerciosList) {
        final stats = await ReviewService().getComercioRatingStats(comercio['id']);
        comercio['averageRating'] = stats['average'];
        comercio['totalReviews'] = stats['total'];
      }

      if (mounted) {
        setState(() {
          _favoritesComercios = comerciosList;
          _filteredFavorites = _favoritesComercios;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error carregant favorits: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _toggleFavorito(String comercioId) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    // Optimistic UI update - treure immediatament
    setState(() {
      _favoritoIds.remove(comercioId);
      _favoritesComercios.removeWhere((c) => c['id'] == comercioId);
      _filterFavorites();
    });

    try {
      // Actualitzar Firestore
      final newFavoritos = _favoritoIds.toList();
      await FirebaseFirestore.instance
          .collection('clients')
          .doc(user.uid)
          .update({'favoritos': newFavoritos});
    } catch (e) {
      // Si falla, revertir canvis
      if (mounted) {
        setState(() {
          _favoritoIds.add(comercioId);
        });
        await _loadFavorites(); // Recarregar
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error eliminant favorit: $e'),
              backgroundColor: AppColors.error,
            ),
          );
        }
      }
    }
  }

  void _filterFavorites() {
    setState(() {
      _filteredFavorites = _favoritesComercios.where((comercio) {
        final matchesSearch = _searchQuery.isEmpty ||
            comercio['nom']
                .toString()
                .toLowerCase()
                .contains(_searchQuery.toLowerCase());
        final matchesCategory = _selectedCategory == null ||
            comercio['categoria'] == _selectedCategory;
        return matchesSearch && matchesCategory;
      }).toList();
    });
  }

  void _showCategoryFilter() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Filtrar per categoria'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildCategoryOption(null, 'Totes les categories'),
              const Divider(),
              _buildCategoryOption('General', 'General'),
              _buildCategoryOption('Moda', 'Moda'),
              _buildCategoryOption('Hostaleria', 'Hostaleria'),
              _buildCategoryOption('Alimentació', 'Alimentació'),
              _buildCategoryOption('Salut i bellesa', 'Salut i bellesa'),
              _buildCategoryOption('Tecnologia', 'Tecnologia'),
              _buildCategoryOption('Serveis', 'Serveis'),
              _buildCategoryOption('Esport', 'Esport'),
              _buildCategoryOption('Altres', 'Altres'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tancar'),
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
        _filterFavorites();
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
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'FAVORITS',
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

          // Filtros
          Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: AppConstants.paddingLarge),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildFilterChip('Tots', _selectedCategory == null, () {
                  setState(() {
                    _selectedCategory = null;
                    _filterFavorites();
                  });
                }),
                  const SizedBox(width: 8),
                  _buildFilterChip(
                    'Categories',
                    _selectedCategory != null,
                    _showCategoryFilter,
                  ),
                  const SizedBox(width: 8),
                  _buildFilterChip('Municipis', false, () {}),
                  const SizedBox(width: 8),
                  _buildFilterChip('Label', false, () {}),
                ],
              ),
            ),
          ),

          const SizedBox(height: AppConstants.paddingMedium),

          // Buscador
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
                  _filterFavorites();
                },
              ),
            ),
          ),

          const SizedBox(height: AppConstants.paddingMedium),

          // Llista de favorits
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: AppColors.primary,
                    ),
                  )
                : _filteredFavorites.isEmpty
                    ? _buildEmptyState()
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(
                            horizontal: AppConstants.paddingMedium),
                        itemCount: _filteredFavorites.length,
                        itemBuilder: (context, index) {
                          final comercio = _filteredFavorites[index];
                          final comercioId = comercio['id'];
                          return ComercioCard(
                            comercioData: comercio,
                            isFavorite: _favoritoIds.contains(comercioId),
                            averageRating: comercio['averageRating'],
                            totalReviews: comercio['totalReviews'] ?? 0,
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ComercPublicProfileScreen(
                                    comercioId: comercioId,
                                  ),
                                ),
                              );
                            },
                            onFavoriteTap: () => _toggleFavorito(comercioId),
                          );
                        },
                      ),
          ),
        ],
      ),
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
            color:
                isSelected ? AppColors.white : AppColors.textPrimary,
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
              Icons.favorite_border,
              size: 80,
              color: AppColors.primary.withValues(alpha: 0.3),
            ),
            const SizedBox(height: 24),
            const Text(
              'Encara no tens cap favorit',
              style: TextStyle(
                fontSize: 18,
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: () {
                // Tornar al ClientHome i canviar a la tab del mapa
                Navigator.of(context).popUntil((route) => route.isFirst);
                // Executar callback per canviar a la tab del mapa
                widget.onNavigateToMap?.call();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 16,
                ),
              ),
              child: const Text('Explora els comerços'),
            ),
          ],
        ),
      ),
    );
  }
}
