import 'package:flutter/material.dart';
import 'package:somlocal/utils/colors.dart';

class ComercLogoWidget extends StatelessWidget {
  final String? logoUrl;
  final double size;

  const ComercLogoWidget({
    super.key,
    this.logoUrl,
    this.size = 150,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(40),
      ),
      child: logoUrl != null
          ? ClipRRect(
              borderRadius: BorderRadius.circular(40),
              child: Image.network(logoUrl!, fit: BoxFit.cover),
            )
          : Icon(
              Icons.person,
              size: size * 0.5,
              color: AppColors.primary,
            ),
    );
  }
}
