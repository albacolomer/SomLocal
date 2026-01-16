import 'package:flutter/material.dart';
import 'package:somlocal/utils/colors.dart';
import 'package:somlocal/utils/constants.dart';

class AppTextStyles {
  // titles
  static const TextStyle title = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.bold,
    color: AppColors.textPrimary,
  );

  // Labels de inputs
  static const TextStyle inputLabel = TextStyle(
    fontSize: 14,
    color: AppColors.textPrimary,
  );

  // button text
  static const TextStyle buttonText = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: AppColors.white,
  );

  // Links
  static const TextStyle link = TextStyle(
    fontSize: 14,
    color: AppColors.textPrimary,
  );

  static const TextStyle linkBold = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.bold,
    color: AppColors.textPrimary,
  );

  // error text
  static const TextStyle error = TextStyle(
    fontSize: 14,
    color: AppColors.error,
  );
}

class AppDecorations {
  // Decoration for inputs
  static InputDecoration inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: AppTextStyles.inputLabel,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
        borderSide: const BorderSide(color: AppColors.widgetSecondary),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
        borderSide: const BorderSide(color: AppColors.widgetSecondary),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
        borderSide: const BorderSide(color: AppColors.primary, width: 2),
      ),
      filled: true,
      fillColor: AppColors.white,
    );
  }

  // Style for primary buttons
  static ButtonStyle primaryButtonStyle = ElevatedButton.styleFrom(
    backgroundColor: AppColors.primary,
    foregroundColor: AppColors.white,
    minimumSize: const Size(double.infinity, AppConstants.buttonHeight),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppConstants.borderRadiusLarge),
    ),
    elevation: 4,
    shadowColor: Colors.black.withValues(alpha: 0.3),
  );
}
