import 'package:flutter/material.dart';
import 'package:somlocal/utils/colors.dart';
import 'package:somlocal/utils/constants.dart';

class ProductCategorySelector extends StatelessWidget {
  final String currentCategory;
  final Function(String) onSave;

  const ProductCategorySelector({
    super.key,
    required this.currentCategory,
    required this.onSave,
  });

  static const List<String> productCategories = [
    "Decoració",
    "Cosmètica",
    "Mobles",
    "Papereria",
    "Joguines",
    "Roba i complements",
    "Alimentació",
    "Begudes",
    "Llibres",
    "Art i manualitats",
    "Electrònica",
    "Jardineria",
    "Esport i aire lliure",
    "Casa i cuina",
    "Altres"
  ];

  Future<void> _showCategoryDialog(BuildContext context) async {
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Seleccionar categoria'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: productCategories.length,
            itemBuilder: (context, index) {
              final category = productCategories[index];
              final isSelected = category == currentCategory;

              return ListTile(
                title: Text(category),
                leading: Radio<String>(
                  value: category,
                  groupValue: currentCategory,
                  onChanged: (value) => Navigator.pop(context, value),
                  activeColor: AppColors.primary,
                ),
                selected: isSelected,
                selectedTileColor: AppColors.primary.withValues(alpha: 0.1),
                onTap: () => Navigator.pop(context, category),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel·lar'),
          ),
        ],
      ),
    );

    if (result != null && result != currentCategory) {
      onSave(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _showCategoryDialog(context),
      child: Container(
        margin: const EdgeInsets.only(bottom: AppConstants.paddingMedium),
        padding: const EdgeInsets.all(AppConstants.paddingMedium),
        decoration: BoxDecoration(
          color: AppColors.widgetSecondary,
          borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
        ),
        child: Row(
          children: [
            const Icon(Icons.category, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Categoria',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    currentCategory,
                    style: const TextStyle(fontSize: 16),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_drop_down,
              size: 24,
              color: AppColors.primary,
            ),
          ],
        ),
      ),
    );
  }
}
