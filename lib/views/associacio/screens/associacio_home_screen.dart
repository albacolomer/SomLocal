import 'package:flutter/material.dart';
import 'package:somlocal/utils/styles.dart';

class AssociacioHomeScreen extends StatelessWidget {
  const AssociacioHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Text(
        'Pantalla Home',
        style: AppTextStyles.title,
      ),
    );
  }
}
