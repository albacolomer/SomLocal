import 'package:flutter/material.dart';
import 'package:somlocal/utils/colors.dart';
import 'package:somlocal/utils/constants.dart';
import 'package:somlocal/views/comerç/widgets/comerc_logo_widget.dart';
import 'package:somlocal/views/comerç/widgets/comerc_rating_widget.dart';
import 'package:somlocal/views/comerç/widgets/comerc_menu_button.dart';
import 'package:somlocal/views/comerç/screens/comerc_public_profile_screen.dart';

class ComercDashboardScreen extends StatelessWidget {
  final String comecioName;
  final String? logoUrl;
  final VoidCallback? onProductsPressed;

  const ComercDashboardScreen({
    super.key,
    required this.comecioName,
    this.logoUrl,
    this.onProductsPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppConstants.paddingLarge),
      child: Column(
        children: [
          const SizedBox(height: 20),

          // Logo
          ComercLogoWidget(logoUrl: logoUrl),

          const SizedBox(height: 20),

          // Nombre del comercio
          Text(
            comecioName,
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),

          const SizedBox(height: 30),

          // Valoraciones (placeholder)
          ComercRatingWidget(rating: null),

          const SizedBox(height: 40),

          // Botones
          ComercMenuButton(
            text: "Productes",
            onTap: onProductsPressed ?? () {},
          ),

          const SizedBox(height: 16),

          ComercMenuButton(
            text: "Promocions",
            onTap: () {
              // TODO: Navegar a promociones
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
