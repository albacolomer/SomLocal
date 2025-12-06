import 'package:flutter/material.dart';
import 'package:somlocal/utils/colors.dart';
import 'package:somlocal/views/associacio/screens/associacio_home_screen.dart';
import 'package:somlocal/views/associacio/screens/associacio_comercios_screen.dart';
import 'package:somlocal/views/associacio/screens/associacio_campanyes_screen.dart';
import 'package:somlocal/views/associacio/screens/associacio_profile_screen.dart';

class AssociacioHomeView extends StatefulWidget {
  const AssociacioHomeView({super.key});

  @override
  State<AssociacioHomeView> createState() => _AssociacioHomeViewState();
}

class _AssociacioHomeViewState extends State<AssociacioHomeView> {
  int _currentIndex = 0;

  List<Widget> get _screens => [
        const AssociacioHomeScreen(), // Home (pantalla de bienvenida)
        const AssociacioComerciosScreen(), // Comercios
        const AssociacioCampanyesScreen(), // Campanyes i Promocions
        const AssociacioProfileScreen(), // Perfil
      ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: _screens[_currentIndex],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) {
            setState(() {
              _currentIndex = index;
            });
          },
          type: BottomNavigationBarType.fixed,
          backgroundColor: AppColors.background,
          selectedItemColor: AppColors.white,
          unselectedItemColor: AppColors.primary,
          showSelectedLabels: false,
          showUnselectedLabels: false,
          elevation: 0,
          items: [
            BottomNavigationBarItem(
              icon: _buildNavIcon(Icons.home, 0),
              label: '',
            ),
            BottomNavigationBarItem(
              icon: _buildNavIcon(Icons.shopping_cart, 1),
              label: '',
            ),
            BottomNavigationBarItem(
              icon: _buildNavIcon(Icons.campaign, 2),
              label: '',
            ),
            BottomNavigationBarItem(
              icon: _buildNavIcon(Icons.person, 3),
              label: '',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavIcon(IconData icon, int index) {
    final isSelected = _currentIndex == index;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isSelected ? AppColors.primary : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        boxShadow: isSelected
            ? [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: Icon(
        icon,
        color: isSelected ? AppColors.white : AppColors.primary,
        size: 26,
      ),
    );
  }
}
