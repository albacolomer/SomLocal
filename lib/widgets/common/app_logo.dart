import 'package:flutter/material.dart';

class AppLogo extends StatelessWidget {
  final double width;

  const AppLogo({
    super.key,
    this.width = 300,
  });

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      "assets/logo.png",
      width: width,
    );
  }
}
