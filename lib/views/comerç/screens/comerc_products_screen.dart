import 'package:flutter/material.dart';
import 'package:somlocal/utils/styles.dart';

class ComercProductsScreen extends StatelessWidget {
  const ComercProductsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        "Productes",
        style: AppTextStyles.title,
      ),
    );
  }
}
