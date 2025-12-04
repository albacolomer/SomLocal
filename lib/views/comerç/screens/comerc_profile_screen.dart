import 'package:flutter/material.dart';
import 'package:somlocal/utils/styles.dart';

class ComercProfileScreen extends StatelessWidget {
  const ComercProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        "Perfil comercio",
        style: AppTextStyles.title,
      ),
    );
  }
}
