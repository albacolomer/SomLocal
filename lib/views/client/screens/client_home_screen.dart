import 'package:flutter/material.dart';
import 'package:somlocal/utils/styles.dart';

class ClientHomeScreen extends StatelessWidget {
  const ClientHomeScreen({super.key});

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
