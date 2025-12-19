import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:somlocal/utils/colors.dart';
import 'package:somlocal/utils/constants.dart';
import 'package:somlocal/utils/styles.dart';
import 'package:somlocal/views/client/widgets/comercio_card.dart';
import 'package:somlocal/views/comerç/screens/comerc_public_profile_screen.dart';
import 'package:somlocal/services/review_service.dart';

class ClientMapScreen extends StatefulWidget {
  const ClientMapScreen({super.key});

  @override
  State<ClientMapScreen> createState() => _ClientMapScreenState();
}

class _ClientMapScreenState extends State<ClientMapScreen> {
  List<Map<String, dynamic>> _comercios = [];
  List<Map<String, dynamic>> _comerciosFiltrados = [];
  Set<String> _favoritos = {};
  bool _loading = true;
  String _searchQuery = '';
  String? _selectedCategory;
  bool _showOnlyFavorites = false;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadComercios();
    _loadFavoritos();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadComercios() async {
    setState(() => _loading = true);

    try {
      final snapshot =
          await FirebaseFirestore.instance.collection('comercos').get();

      // Carregar comerços amb les seves estadístiques de ressenyes
      final comerciosList = snapshot.docs.map((doc) {
        return {
          'id': doc.id,
          ...doc.data(),
        };
      }).toList();

      // Carregar stats de ressenyes per cada comerç
      for (var comercio in comerciosList) {
        final stats = await ReviewService().getComercioRatingStats(comercio['id']);
        comercio['averageRating'] = stats['average'];
        comercio['totalReviews'] = stats['total'];
      }

      if (mounted) {
        setState(() {
          _comercios = comerciosList;
          _comerciosFiltrados = _comercios;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error carregant comerços: $e'),
            backgroundColor: AppColors.error,
          ),
        );
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _loadFavoritos() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        final doc = await FirebaseFirestore.instance
            .collection('clients')
            .doc(user.uid)
            .get();

        if (mounted && doc.exists) {
          final data = doc.data();
          setState(() {
            _favoritos = Set<String>.from(data?['favoritos'] ?? []);
          });
        }
      } catch (e) {
        // Si el campo favoritos no existe, continuar normalmente
        setState(() {
          _favoritos = {};
        });
      }
    }
  }

  Future<void> _toggleFavorito(String comercioId) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    setState(() {
      if (_favoritos.contains(comercioId)) {
        _favoritos.remove(comercioId);
      } else {
        _favoritos.add(comercioId);
      }
    });

    try {
      await FirebaseFirestore.instance
          .collection('clients')
          .doc(user.uid)
          .update({'favoritos': _favoritos.toList()});
    } catch (e) {
      // Si falla el update, intentar set (por si no existe el campo)
      try {
        await FirebaseFirestore.instance
            .collection('clients')
            .doc(user.uid)
            .set({'favoritos': _favoritos.toList()}, SetOptions(merge: true));
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error guardant favorit: $e'),
              backgroundColor: AppColors.error,
            ),
          );
        }
      }
    }

    // Si el filtre de favorits està actiu, re-aplicar filtres
    if (_showOnlyFavorites) {
      _filterComercios();
    }
  }

  void _filterComercios() {
    setState(() {
      _comerciosFiltrados = _comercios.where((comercio) {
        // Filtro por búsqueda
        final matchesSearch = _searchQuery.isEmpty ||
            comercio['nom']
                .toString()
                .toLowerCase()
                .contains(_searchQuery.toLowerCase());

        // Filtro por categoría
        final matchesCategory = _selectedCategory == null ||
            comercio['categoria'] == _selectedCategory;

        // Filtro por favorits
        final matchesFavorites = !_showOnlyFavorites ||
            _favoritos.contains(comercio['id']);

        return matchesSearch && matchesCategory && matchesFavorites;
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
              _buildCategoryOption('Alimentació', 'Alimentació'),
              _buildCategoryOption('Roba', 'Roba'),
              _buildCategoryOption('Tecnologia', 'Tecnologia'),
              _buildCategoryOption('Restaurants', 'Restaurants'),
              _buildCategoryOption('Serveis', 'Serveis'),
              _buildCategoryOption('Salut', 'Salut'),
              _buildCategoryOption('Bellesa', 'Bellesa'),
              _buildCategoryOption('Esports', 'Esports'),
              _buildCategoryOption('General', 'General'),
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
        _filterComercios();
        Navigator.pop(context);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Título
        Padding(
          padding: const EdgeInsets.all(AppConstants.paddingLarge),
          child: const Text(
            'MAPA COMERÇOS',
            style: AppTextStyles.title,
          ),
        ),

        // Buscador
        Padding(
          padding:
              const EdgeInsets.symmetric(horizontal: AppConstants.paddingLarge),
          child: TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Cercar',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: AppColors.widgetSecondary,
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

        const SizedBox(height: AppConstants.paddingMedium),

        // Filtros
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
                const SizedBox(width: 8),
                _buildFilterChip('Municipis', false, () {}),
                const SizedBox(width: 8),
                _buildFilterChip(
                  'Preferits',
                  _showOnlyFavorites,
                  () {
                    setState(() {
                      _showOnlyFavorites = !_showOnlyFavorites;
                      _filterComercios();
                    });
                  },
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: AppConstants.paddingMedium),

        // Mapa Placeholder
        Container(
          height: 300,
          margin: const EdgeInsets.symmetric(
              horizontal: AppConstants.paddingLarge),
          decoration: BoxDecoration(
            color: AppColors.widgetSecondary,
            borderRadius:
                BorderRadius.circular(AppConstants.borderRadiusMedium),
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.3),
              width: 2,
            ),
          ),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.map,
                  size: 60,
                  color: AppColors.primary.withValues(alpha: 0.5),
                ),
                const SizedBox(height: 8),
                Text(
                  'Mapa va aquí',
                  style: TextStyle(
                    fontSize: 18,
                    color: AppColors.textPrimary.withValues(alpha: 0.7),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: AppConstants.paddingMedium),

        // Listado de comercios
        Expanded(
          child: _loading
              ? const Center(
                  child: CircularProgressIndicator(
                    color: AppColors.primary,
                  ),
                )
              : _comerciosFiltrados.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.store_outlined,
                            size: 60,
                            color: AppColors.primary.withValues(alpha: 0.3),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'No s\'han trobat comerços',
                            style: TextStyle(
                              fontSize: 16,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      itemCount: _comerciosFiltrados.length,
                      itemBuilder: (context, index) {
                        final comercio = _comerciosFiltrados[index];
                        final comercioId = comercio['id'];
                        return ComercioCard(
                          comercioData: comercio,
                          isFavorite: _favoritos.contains(comercioId),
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
    );
  }

  Widget _buildFilterChip(String label, bool isSelected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : AppColors.widgetSecondary,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? AppColors.white : AppColors.textPrimary,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}
