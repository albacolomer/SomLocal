import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:somlocal/utils/colors.dart';
import 'package:somlocal/utils/constants.dart';
import 'package:somlocal/views/comerç/screens/comerc_public_products_screen.dart';

class ComercPublicProfileScreen extends StatefulWidget {
  final String? comercioId; // null = ver propio perfil, string = ver otro comercio

  const ComercPublicProfileScreen({
    super.key,
    this.comercioId,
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

  @override
  void initState() {
    super.initState();
    _loadComercData();
    _loadFavoriteStatus();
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
            child: const Text('Tancar'),
          ),
        ],
      ),
    );
  }

  void _showContactInfo(String type, String value, IconData icon, Color color) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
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
            child: const Text('Tancar'),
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
          color: AppColors.widgetSecondary,
          borderRadius: BorderRadius.circular(12),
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

                    // Mostrar favorito solo si estamos viendo otro comercio
                    if (widget.comercioId != null)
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
                    color: AppColors.widgetSecondary,
                    borderRadius:
                        BorderRadius.circular(AppConstants.borderRadiusMedium),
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
                      color: AppColors.widgetSecondary,
                      borderRadius:
                          BorderRadius.circular(AppConstants.borderRadiusMedium),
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
                  onTap: () {
                    // TODO: Navigate to ofertes
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppConstants.paddingMedium,
                      vertical: AppConstants.paddingMedium,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.widgetSecondary,
                      borderRadius:
                          BorderRadius.circular(AppConstants.borderRadiusMedium),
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
                      mainAxisAlignment: MainAxisAlignment.start,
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

              // Sección de reseñas - solo mostrar si es cliente viendo comercio
              if (widget.comercioId != null)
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
                            onPressed: () {
                              setState(() {
                                _selectedRating = index + 1;
                              });
                            },
                          );
                        }),
                      ),

                      const SizedBox(height: 16),

                      // TextField para la reseña
                      TextField(
                        controller: _ressenhaController,
                        maxLines: 5,
                        decoration: InputDecoration(
                          hintText: 'Escriu la teva ressenya...',
                          filled: true,
                          fillColor: AppColors.widgetSecondary,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(
                              AppConstants.borderRadiusMedium,
                            ),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Botón enviar (deshabilitado por ahora)
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () {
                            // TODO: Implementar envío de reseña
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Funcionalitat en desenvolupament'),
                                backgroundColor: AppColors.primary,
                              ),
                            );
                          },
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

              const SizedBox(height: AppConstants.paddingLarge),
            ],
          ),
        ),
      ),
    );
  }
}
