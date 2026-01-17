import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:somlocal/utils/colors.dart';
import 'package:somlocal/utils/constants.dart';
import 'package:somlocal/views/comerç/screens/comerc_public_products_screen.dart';
import 'package:somlocal/views/comerç/screens/comerc_public_reviews_screen.dart';
import 'package:somlocal/views/comerç/screens/comerc_campaigns_screen.dart';
import 'package:somlocal/models/review.dart';
import 'package:somlocal/services/review_service.dart';

class ComercPublicProfileScreen extends StatefulWidget {
  final String? comercioId; // null = ver propio perfil, string = ver otro comercio
  final bool isFromAssociacio; // true si es visualitza des del rol associació

  const ComercPublicProfileScreen({
    super.key,
    this.comercioId,
    this.isFromAssociacio = false,
  });

  @override
  State<ComercPublicProfileScreen> createState() =>
      _ComercPublicProfileScreenState();
}

class _ComercPublicProfileScreenState extends State<ComercPublicProfileScreen> {
  Map<String, dynamic>? _comecioData;
  bool _loading = true;
  bool _isFavorite = false; // Solo se usa si widget.comercioId != null
  int _selectedRating = 0; // Rating seleccionado por el usuario
  final _ressenhaController = TextEditingController();
  Review? _existingReview; // Ressenya existent del client
  bool _loadingReview = false;
  double? _averageRating; // Mitjana de ressenyes
  int _totalReviews = 0; // Total de ressenyes

  @override
  void initState() {
    super.initState();
    _loadComercData();
    _loadFavoriteStatus();
    _loadRatingStats();
    if (widget.comercioId != null) {
      _loadExistingReview();
    }
  }

  @override
  void dispose() {
    _ressenhaController.dispose();
    super.dispose();
  }

  Future<void> _loadComercData() async {
    // Si comercioId es null, cargar el comercio actual (propio perfil)
    // Si no, cargar el comercio especificado
    final comercioIdToLoad = widget.comercioId ??
        FirebaseAuth.instance.currentUser?.uid;

    if (comercioIdToLoad != null) {
      final doc = await FirebaseFirestore.instance
          .collection("comercos")
          .doc(comercioIdToLoad)
          .get();

      if (doc.exists && mounted) {
        setState(() {
          _comecioData = doc.data();
          _loading = false;
        });
      }
    }
  }

  Future<void> _loadFavoriteStatus() async {
    // Solo cargar si estamos viendo otro comercio (widget.comercioId != null)
    if (widget.comercioId == null) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        final doc = await FirebaseFirestore.instance
            .collection('clients')
            .doc(user.uid)
            .get();

        if (mounted && doc.exists) {
          final data = doc.data();
          final favoritos = List<String>.from(data?['favoritos'] ?? []);
          setState(() {
            _isFavorite = favoritos.contains(widget.comercioId);
          });
        }
      } catch (e) {
        // Si falla, dejar como no favorito
        if (mounted) {
          setState(() {
            _isFavorite = false;
          });
        }
      }
    }
  }

  Future<void> _toggleFavorite() async {
    if (widget.comercioId == null) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    setState(() {
      _isFavorite = !_isFavorite;
    });

    try {
      final doc = await FirebaseFirestore.instance
          .collection('clients')
          .doc(user.uid)
          .get();

      final data = doc.data();
      final favoritos = List<String>.from(data?['favoritos'] ?? []);

      if (_isFavorite) {
        favoritos.add(widget.comercioId!);
      } else {
        favoritos.remove(widget.comercioId);
      }

      await FirebaseFirestore.instance
          .collection('clients')
          .doc(user.uid)
          .set({'favoritos': favoritos}, SetOptions(merge: true));
    } catch (e) {
      // Si falla, revertir el estado
      if (mounted) {
        setState(() {
          _isFavorite = !_isFavorite;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error guardant favorit: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _loadExistingReview() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || widget.comercioId == null) return;

    setState(() => _loadingReview = true);

    try {
      final review = await ReviewService().getClientReviewForComercio(
        user.uid,
        widget.comercioId!,
      );

      if (mounted) {
        setState(() {
          _existingReview = review;
          if (review != null) {
            _selectedRating = review.rating;
            _ressenhaController.text = review.comentari ?? '';
          }
          _loadingReview = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loadingReview = false);
      }
    }
  }

  Future<void> _loadRatingStats() async {
    final comercioIdToLoad = widget.comercioId ??
        FirebaseAuth.instance.currentUser?.uid;

    if (comercioIdToLoad == null) return;

    try {
      final stats = await ReviewService().getComercioRatingStats(
        comercioIdToLoad,
      );

      if (mounted) {
        setState(() {
          _averageRating = stats['average'];
          _totalReviews = stats['total'];
        });
      }
    } catch (e) {
      // Error carregant stats, deixar valors per defecte
    }
  }

  Future<void> _submitReview() async {
    if (_selectedRating == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Si us plau, selecciona una puntuació'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null || widget.comercioId == null) return;

    try {
      // Carregar dades del client
      final clientDoc = await FirebaseFirestore.instance
          .collection('clients')
          .doc(user.uid)
          .get();

      if (!clientDoc.exists) return;

      final clientData = clientDoc.data()!;

      final review = Review(
        id: '', // Firestore generarà l'ID
        comercioId: widget.comercioId!,
        clientId: user.uid,
        rating: _selectedRating,
        comentari: _ressenhaController.text.trim().isEmpty
            ? null
            : _ressenhaController.text.trim(),
        timestamp: DateTime.now(),
        clientNom: clientData['nom'],
        clientCognoms: clientData['cognoms'],
        clientPhotoUrl: clientData['foto_perfil_url'],
      );

      await ReviewService().addReview(review);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ressenya publicada correctament'),
            backgroundColor: AppColors.primary,
          ),
        );

        // Recarregar ressenya i stats
        await _loadExistingReview();
        await _loadRatingStats();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error publicant ressenya: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Map<String, dynamic> _getScheduleStatus() {
    if (_comecioData?['horarios'] == null) {
      return {'text': 'Horari no especificat', 'isOpen': false};
    }

    final now = DateTime.now();
    final daysOfWeek = [
      'dilluns',
      'dimarts',
      'dimecres',
      'dijous',
      'divendres',
      'dissabte',
      'diumenge'
    ];
    final currentDay = daysOfWeek[now.weekday - 1];

    final horarios = _comecioData!['horarios'] as Map<String, dynamic>;
    final todaySchedule = horarios[currentDay];

    if (todaySchedule == null) {
      return {'text': 'Horari no especificat', 'isOpen': false};
    }

    final tancat = todaySchedule['tancat'] as bool? ?? false;
    if (tancat) {
      return {'text': 'Tancat', 'isOpen': false};
    }

    final obre = todaySchedule['obre'] as String? ?? '';
    final tanca = todaySchedule['tanca'] as String? ?? '';

    // Parse current time and schedule times
    final currentTime = TimeOfDay.now();
    final obreTime = _parseTimeOfDay(obre);
    final tancaTime = _parseTimeOfDay(tanca);

    if (obreTime == null || tancaTime == null) {
      return {'text': 'Horari no especificat', 'isOpen': false};
    }

    // Check if current time is within opening hours
    final currentMinutes = currentTime.hour * 60 + currentTime.minute;
    final obreMinutes = obreTime.hour * 60 + obreTime.minute;
    final tancaMinutes = tancaTime.hour * 60 + tancaTime.minute;

    final isOpen = currentMinutes >= obreMinutes && currentMinutes < tancaMinutes;

    return {
      'text': isOpen ? 'Obert' : 'Tancat',
      'isOpen': isOpen,
    };
  }

  TimeOfDay? _parseTimeOfDay(String time) {
    try {
      final parts = time.split(':');
      if (parts.length == 2) {
        final hour = int.parse(parts[0]);
        final minute = int.parse(parts[1]);
        return TimeOfDay(hour: hour, minute: minute);
      }
    } catch (e) {
      return null;
    }
    return null;
  }

  void _showScheduleDialog() {
    if (_comecioData?['horarios'] == null) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Horari'),
          content: const Text('Horari no especificat'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Tancar'),
            ),
          ],
        ),
      );
      return;
    }

    final horarios = _comecioData!['horarios'] as Map<String, dynamic>;
    final daysOfWeek = [
      'dilluns',
      'dimarts',
      'dimecres',
      'dijous',
      'divendres',
      'dissabte',
      'diumenge'
    ];

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.background,
        title: const Text('Horari'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: daysOfWeek.map((day) {
              final schedule = horarios[day];
              String scheduleText = 'No especificat';

              if (schedule != null) {
                final tancat = schedule['tancat'] as bool? ?? false;
                if (tancat) {
                  scheduleText = 'Tancat';
                } else {
                  final obre = schedule['obre'] as String? ?? '';
                  final tanca = schedule['tanca'] as String? ?? '';
                  if (obre.isNotEmpty && tanca.isNotEmpty) {
                    scheduleText = '$obre - $tanca';
                  }
                }
              }

              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      day[0].toUpperCase() + day.substring(1),
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(scheduleText),
                  ],
                ),
              );
            }).toList(),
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

  void _navigateToCampaigns() {
    final comercioIdForCampaigns = widget.comercioId ??
        FirebaseAuth.instance.currentUser?.uid;

    if (comercioIdForCampaigns != null) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ComercCampaignsScreen(
            comercioId: comercioIdForCampaigns,
            associacioIds: List<String>.from(_comecioData?['associacio_ids'] ?? []),
          ),
        ),
      );
    }
  }

  void _showContactInfo(String type, String value, IconData icon, Color color) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.background,
        title: Row(
          children: [
            Icon(icon, color: color),
            const SizedBox(width: 8),
            Text(type),
          ],
        ),
        content: SelectableText(
          value,
          style: const TextStyle(fontSize: 18),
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

  Widget _buildContactIcon(
      IconData icon, Color color, String type, String? value) {
    if (value == null || value.isEmpty) return const SizedBox.shrink();

    return GestureDetector(
      onTap: () => _showContactInfo(type, value, icon, color),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Icon(icon, color: color, size: 32),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: CircularProgressIndicator(
            color: AppColors.primary,
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header with back button
              Padding(
                padding: const EdgeInsets.all(AppConstants.paddingMedium),
                child: IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => Navigator.pop(context),
                ),
              ),

              // Logo and main info
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: AppConstants.paddingLarge),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Logo
                    Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20),
                        image: _comecioData?['logo_url'] != null
                            ? DecorationImage(
                                image: NetworkImage(_comecioData!['logo_url']),
                                fit: BoxFit.cover,
                              )
                            : null,
                      ),
                      child: _comecioData?['logo_url'] == null
                          ? Icon(
                              Icons.store,
                              size: 50,
                              color: AppColors.primary.withValues(alpha: 0.5),
                            )
                          : null,
                    ),

                    const SizedBox(width: 16),

                    // Name, category, rating
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _comecioData?['nom'] ?? 'Sense nom',
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _comecioData?['categoria'] ?? 'Categoria',
                            style: TextStyle(
                              fontSize: 16,
                              color: AppColors.textPrimary.withValues(alpha: 0.7),
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (_totalReviews > 0)
                            Row(
                              children: [
                                ...List.generate(5, (index) {
                                  if (index < _averageRating!.floor()) {
                                    return const Icon(
                                      Icons.star,
                                      color: AppColors.primary,
                                      size: 16,
                                    );
                                  } else if (index < _averageRating!) {
                                    return const Icon(
                                      Icons.star_half,
                                      color: AppColors.primary,
                                      size: 16,
                                    );
                                  } else {
                                    return const Icon(
                                      Icons.star_border,
                                      color: AppColors.primary,
                                      size: 16,
                                    );
                                  }
                                }),
                                const SizedBox(width: 8),
                                Text(
                                  '${_averageRating!.toStringAsFixed(1)} ($_totalReviews)',
                                  style: const TextStyle(fontSize: 14),
                                ),
                              ],
                            )
                          else
                            Text(
                              'Encara no hi ha cap ressenya',
                              style: TextStyle(
                                fontSize: 14,
                                color: AppColors.textPrimary.withValues(alpha: 0.6),
                              ),
                            ),
                        ],
                      ),
                    ),

                    // Mostrar favorito solo si estamos viendo otro comercio y NO es desde associació
                    if (widget.comercioId != null && !widget.isFromAssociacio)
                      IconButton(
                        icon: Icon(
                          _isFavorite ? Icons.favorite : Icons.favorite_border,
                          color: _isFavorite ? AppColors.primary : AppColors.textPrimary,
                          size: 32,
                        ),
                        onPressed: _toggleFavorite,
                      ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Location and schedule
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: AppConstants.paddingLarge),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.location_on, size: 20),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            _comecioData?['adreca'] ?? 'C/location...',
                            style: const TextStyle(fontSize: 14),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: _showScheduleDialog,
                      child: Row(
                        children: [
                          Builder(
                            builder: (context) {
                              final status = _getScheduleStatus();
                              return Text(
                                status['text'],
                                style: TextStyle(
                                  fontSize: 14,
                                  color: status['isOpen'] ? Colors.green : AppColors.error,
                                  fontWeight: FontWeight.w500,
                                ),
                              );
                            },
                          ),
                          const SizedBox(width: 4),
                          const Icon(Icons.keyboard_arrow_down, size: 16),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Description
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: AppConstants.paddingLarge),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppConstants.paddingMedium),
                  decoration: BoxDecoration(
                    color: AppColors.background,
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
                  child: Text(
                    _comecioData?['descripcio'] ?? 'Descripcio ...',
                    style: const TextStyle(fontSize: 14),
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Productes button
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: AppConstants.paddingLarge),
                child: GestureDetector(
                  onTap: () {
                    final comercioIdForProducts = widget.comercioId ??
                        FirebaseAuth.instance.currentUser?.uid;

                    if (comercioIdForProducts != null) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ComercPublicProductsScreen(
                            comercioId: comercioIdForProducts,
                          ),
                        ),
                      );
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppConstants.paddingMedium,
                      vertical: AppConstants.paddingMedium,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.background,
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
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Productes',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Icon(Icons.arrow_forward_ios, size: 16),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Ofertes i campanyes button
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: AppConstants.paddingLarge),
                child: GestureDetector(
                  onTap: () => _navigateToCampaigns(),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppConstants.paddingMedium,
                      vertical: AppConstants.paddingMedium,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.background,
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
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Ofertes i campanyes',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Icon(Icons.arrow_forward_ios, size: 16),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Contacte's section
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: AppConstants.paddingLarge),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Contacte'ns:",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _buildContactIcon(
                          Icons.email,
                          Colors.red,
                          'Email',
                          _comecioData?['email'],
                        ),
                        const SizedBox(width: 12),
                        _buildContactIcon(
                          Icons.phone,
                          AppColors.textPrimary,
                          'Telèfon',
                          _comecioData?['telefon'],
                        ),
                        const SizedBox(width: 12),
                        _buildContactIcon(
                          FontAwesomeIcons.whatsapp,
                          Colors.green,
                          'WhatsApp',
                          _comecioData?['whatsapp'],
                        ),
                        const SizedBox(width: 12),
                        _buildContactIcon(
                          FontAwesomeIcons.instagram,
                          Colors.purple,
                          'Instagram',
                          _comecioData?['instagram'] != null &&
                                  _comecioData!['instagram'].toString().isNotEmpty
                              ? '@${_comecioData!['instagram']}'
                              : null,
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Sección de reseñas - solo mostrar si es cliente viendo comercio (no associació)
              if (widget.comercioId != null && !widget.isFromAssociacio)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppConstants.paddingLarge,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Deixen's la teva ressenya:",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Estrellas de rating
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(5, (index) {
                          return IconButton(
                            icon: Icon(
                              index < _selectedRating
                                  ? Icons.star
                                  : Icons.star_border,
                              color: AppColors.primary,
                              size: 32,
                            ),
                            onPressed: _existingReview != null
                                ? null
                                : () {
                                    setState(() {
                                      _selectedRating = index + 1;
                                    });
                                  },
                          );
                        }),
                      ),

                      const SizedBox(height: 16),

                      // TextField para la reseña
                      Container(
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
                          controller: _ressenhaController,
                          maxLines: 5,
                          enabled: _existingReview == null,
                          decoration: InputDecoration(
                            hintText: 'Escriu la teva ressenya...',
                            filled: true,
                            fillColor: AppColors.background,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(
                                AppConstants.borderRadiusMedium,
                              ),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Botón enviar o mensaje si ya existe ressenya
                      if (_existingReview != null)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(
                            AppConstants.paddingMedium,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(
                              AppConstants.borderRadiusMedium,
                            ),
                          ),
                          child: Text(
                            'Ja has posat una ressenya a aquest comerç',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        )
                      else
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _submitReview,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: AppColors.white,
                            ),
                            child: const Text('Enviar ressenya'),
                          ),
                        ),
                    ],
                  ),
                ),

              const SizedBox(height: 24),

              // Llista de ressenyes existents
              if (_totalReviews > 0)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppConstants.paddingLarge,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Ressenyes dels clients:',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 16),

                      FutureBuilder<List<Review>>(
                        future: ReviewService().getComercioReviews(
                          widget.comercioId ??
                              FirebaseAuth.instance.currentUser!.uid,
                          orderBy: 'timestamp',
                        ),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return const Center(
                              child: Padding(
                                padding: EdgeInsets.all(20),
                                child: CircularProgressIndicator(
                                  color: AppColors.primary,
                                ),
                              ),
                            );
                          }

                          if (!snapshot.hasData || snapshot.data!.isEmpty) {
                            return const SizedBox();
                          }

                          // Mostrar només les 3 primeres
                          final reviews = snapshot.data!.take(3).toList();

                          return Column(
                            children: [
                              ...reviews
                                  .map((review) => _buildReviewCard(review)),
                              if (snapshot.data!.length > 3)
                                Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: TextButton(
                                    onPressed: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              ComercPublicReviewsScreen(
                                            comercioId: widget.comercioId ??
                                                FirebaseAuth.instance
                                                    .currentUser!.uid,
                                          ),
                                        ),
                                      );
                                    },
                                    child: Text(
                                      'Veure totes les ressenyes (${snapshot.data!.length})',
                                      style: const TextStyle(
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: AppConstants.paddingLarge),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReviewCard(Review review) {
    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance
          .collection('clients')
          .doc(review.clientId)
          .get(),
      builder: (context, snapshot) {
        // Determinar si el client existeix
        final clientExists = snapshot.hasData && snapshot.data!.exists;
        final clientData = clientExists
            ? snapshot.data!.data() as Map<String, dynamic>?
            : null;

        // Si el client no existeix, mostrar "Usuari eliminat"
        String nom = 'Usuari';
        String cognoms = 'eliminat';
        String? fotoUrl;

        if (clientExists && clientData != null) {
          nom = clientData['nom'] ?? '';
          cognoms = clientData['cognoms'] ?? '';
          fotoUrl = clientData['foto_perfil_url'];
        }

        return Card(
          margin: const EdgeInsets.only(bottom: AppConstants.paddingMedium),
          elevation: 2,
          color: AppColors.background,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppConstants.paddingMedium),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header amb avatar i nom del client
                Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: AppColors.primary.withValues(alpha: 0.2),
                      backgroundImage:
                          fotoUrl != null && fotoUrl.isNotEmpty
                              ? NetworkImage(fotoUrl)
                              : null,
                      child: fotoUrl == null || fotoUrl.isEmpty
                          ? const Icon(
                              Icons.person,
                              color: AppColors.primary,
                            )
                          : null,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$nom $cognoms',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            _formatDate(review.timestamp),
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textPrimary.withValues(alpha: 0.6),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // Estrelles
                Row(
                  children: List.generate(5, (index) {
                    return Icon(
                      index < review.rating ? Icons.star : Icons.star_border,
                      color: AppColors.primary,
                      size: 20,
                    );
                  }),
                ),

                if (review.comentari != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    review.comentari!,
                    style: const TextStyle(fontSize: 14),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }
}
