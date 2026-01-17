import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:somlocal/utils/colors.dart';
import 'package:somlocal/utils/constants.dart';
import 'package:somlocal/utils/styles.dart';
import 'package:somlocal/views/client/widgets/comercio_card.dart';
import 'package:somlocal/views/comerç/screens/comerc_public_profile_screen.dart';
import 'package:somlocal/services/review_service.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:somlocal/services/geocoding_service.dart';
import 'dart:async';
import 'dart:math' show Random;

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

  // Variables del mapa
  GoogleMapController? _mapController;
  Set<Marker> _markers = {};
  LatLng? _initialPosition;
  String? _selectedComercioId;
  final GeocodingService _geocodingService = GeocodingService();
  bool _mapLoading = true;
  static const LatLng _defaultPosition = LatLng(41.5912, 1.5209); // Catalunya

  @override
  void initState() {
    super.initState();
    _loadComercios();
    _loadFavoritos();
    _initializeMap();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _mapController?.dispose();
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

        // Actualitzar pins del mapa amb les noves dades
        _updateMapMarkers();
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

  Future<void> _initializeMap() async {
    setState(() => _mapLoading = true);

    // Wait for commerces to load
    await Future.delayed(const Duration(milliseconds: 500));

    if (_comercios.isEmpty) {
      setState(() {
        _initialPosition = _defaultPosition;
        _mapLoading = false;
      });
      return;
    }

    // Find first commerce with coordinates
    Map<String, dynamic>? comercioWithCoords;
    for (var comercio in _comercios) {
      if (comercio['latitude'] != null && comercio['longitude'] != null) {
        comercioWithCoords = comercio;
        break;
      }
    }

    // If no commerce has coordinates, pick random one and geocode
    if (comercioWithCoords == null) {
      final randomComerc = _comercios[Random().nextInt(_comercios.length)];
      final coords = await _geocodingService.geocodeAddress(
        randomComerc['adreca'] as String,
      );

      if (coords != null && mounted) {
        setState(() {
          _initialPosition = LatLng(coords['latitude']!, coords['longitude']!);
          _mapLoading = false;
        });

        // Update Firestore in background
        _geocodingService.geocodeComercio(randomComerc['id'], randomComerc['adreca']);
      } else {
        setState(() {
          _initialPosition = _defaultPosition;
          _mapLoading = false;
        });
      }
    } else {
      setState(() {
        _initialPosition = LatLng(
          comercioWithCoords!['latitude'] as double,
          comercioWithCoords!['longitude'] as double,
        );
        _mapLoading = false;
      });
    }

    // Generate initial markers
    _updateMapMarkers();
  }

  void _updateMapMarkers() {
    final newMarkers = <Marker>{};

    for (var comercio in _comerciosFiltrados) {
      final lat = (comercio['latitude'] as num?)?.toDouble();
      final lng = (comercio['longitude'] as num?)?.toDouble();

      if (lat == null || lng == null) {
        // Skip commerces without coordinates
        continue;
      }

      final markerId = MarkerId(comercio['id']);
      final marker = Marker(
        markerId: markerId,
        position: LatLng(lat, lng),
        infoWindow: InfoWindow(
          title: comercio['nom'] as String,
          snippet: '${comercio['categoria']} - ${_formatRating(comercio)}',
          onTap: () => _onMarkerTap(comercio['id']),
        ),
        icon: _selectedComercioId == comercio['id']
            ? BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange)
            : BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
        onTap: () {
          setState(() {
            _selectedComercioId = comercio['id'];
          });
          _updateMapMarkers();
        },
      );

      newMarkers.add(marker);
    }

    setState(() {
      _markers = newMarkers;
    });
  }

  String _formatRating(Map<String, dynamic> comercio) {
    final avgRating = comercio['averageRating'] as double?;
    final totalReviews = comercio['totalReviews'] as int? ?? 0;

    if (avgRating != null && totalReviews > 0) {
      return '⭐ ${avgRating.toStringAsFixed(1)} ($totalReviews)';
    }
    return 'Sense ressenyes';
  }

  void _onMarkerTap(String comercioId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ComercPublicProfileScreen(
          comercioId: comercioId,
        ),
      ),
    );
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

    // Actualitzar pins del mapa
    _updateMapMarkers();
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
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Cercar',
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

        // Filtros
        Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: AppConstants.paddingLarge),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildFilterChip('Tots', _selectedCategory == null && !_showOnlyFavorites, () {
                  setState(() {
                    _selectedCategory = null;
                    _showOnlyFavorites = false;
                    _filterComercios();
                  });
                }),
                const SizedBox(width: 8),
                _buildFilterChip(
                  'Categories',
                  _selectedCategory != null,
                  _showCategoryFilter,
                ),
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

        // Mapa
        Container(
          height: 300,
          margin: const EdgeInsets.symmetric(
              horizontal: AppConstants.paddingLarge),
          decoration: BoxDecoration(
            borderRadius:
                BorderRadius.circular(AppConstants.borderRadiusMedium),
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.3),
              width: 2,
            ),
          ),
          child: ClipRRect(
            borderRadius:
                BorderRadius.circular(AppConstants.borderRadiusMedium),
            child: _mapLoading || _initialPosition == null
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const CircularProgressIndicator(
                          color: AppColors.primary,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Carregant mapa...',
                          style: TextStyle(
                            fontSize: 14,
                            color: AppColors.textPrimary.withValues(alpha: 0.7),
                          ),
                        ),
                      ],
                    ),
                  )
                : GoogleMap(
                    initialCameraPosition: CameraPosition(
                      target: _initialPosition!,
                      zoom: 14.0,
                    ),
                    markers: _markers,
                    onMapCreated: (GoogleMapController controller) {
                      _mapController = controller;
                    },
                    myLocationButtonEnabled: false,
                    myLocationEnabled: false,
                    zoomControlsEnabled: true,
                    mapToolbarEnabled: false,
                    compassEnabled: true,
                    buildingsEnabled: true,
                    mapType: MapType.normal,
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
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}
