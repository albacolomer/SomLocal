import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:somlocal/utils/colors.dart';
import 'package:somlocal/utils/constants.dart';
import 'package:somlocal/views/comerç/widgets/comerc_logo_widget.dart';
import 'package:somlocal/views/comerç/widgets/comerc_rating_widget.dart';
import 'package:somlocal/views/comerç/widgets/comerc_menu_button.dart';
import 'package:somlocal/views/comerç/screens/comerc_public_profile_screen.dart';
import 'package:somlocal/views/comerç/screens/comerc_campaigns_screen.dart';
import 'package:somlocal/services/review_service.dart';

class ComercDashboardScreen extends StatefulWidget {
  final String comecioName;
  final String? logoUrl;
  final List<String> associacioIds;
  final VoidCallback? onProductsPressed;

  const ComercDashboardScreen({
    super.key,
    required this.comecioName,
    this.logoUrl,
    required this.associacioIds,
    this.onProductsPressed,
  });

  @override
  State<ComercDashboardScreen> createState() => _ComercDashboardScreenState();
}

class _ComercDashboardScreenState extends State<ComercDashboardScreen> {
  double? _averageRating;
  int _totalReviews = 0;
  bool _loadingStats = false;

  @override
  void initState() {
    super.initState();
    _loadRatingStats();
  }

  Future<void> _loadRatingStats() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    setState(() => _loadingStats = true);

    try {
      final stats = await ReviewService().getComercioRatingStats(user.uid);

      if (mounted) {
        setState(() {
          _averageRating = stats['average'];
          _totalReviews = stats['total'];
          _loadingStats = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loadingStats = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppConstants.paddingLarge),
      child: Column(
        children: [
          const SizedBox(height: 20),

          // Logo
          ComercLogoWidget(logoUrl: widget.logoUrl),

          const SizedBox(height: 20),

          // Nombre del comercio
          Text(
            widget.comecioName,
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),

          const SizedBox(height: 30),

          // Valoraciones
          _loadingStats
              ? const CircularProgressIndicator(color: AppColors.primary)
              : ComercRatingWidget(
                  rating: _averageRating,
                  totalReviews: _totalReviews,
                ),

          const SizedBox(height: 40),

          // Botones
          ComercMenuButton(
            text: "Productes",
            onTap: widget.onProductsPressed ?? () {},
          ),

          const SizedBox(height: 16),

          ComercMenuButton(
            text: "Campanyes i Promocions",
            onTap: () {
              final user = FirebaseAuth.instance.currentUser;
              if (user != null) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ComercCampaignsScreen(
                      comercioId: user.uid,
                      associacioIds: widget.associacioIds,
                    ),
                  ),
                );
              }
            },
          ),

          const SizedBox(height: 16),

          ComercMenuButton(
            text: "Veure perfil públic",
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const ComercPublicProfileScreen(),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
