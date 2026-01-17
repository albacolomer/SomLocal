import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:somlocal/utils/colors.dart';
import 'package:somlocal/views/comerç/screens/comerc_dashboard_screen.dart';
import 'package:somlocal/views/comerç/screens/comerc_products_screen.dart';
import 'package:somlocal/views/comerç/screens/comerc_associations_screen.dart';
import 'package:somlocal/views/comerç/screens/comerc_reviews_screen.dart';
import 'package:somlocal/views/comerç/screens/comerc_profile_screen.dart';

class ComercHomeView extends StatefulWidget {
  const ComercHomeView({super.key});

  @override
  State<ComercHomeView> createState() => _ComercHomeViewState();
}

class _ComercHomeViewState extends State<ComercHomeView> {
  int _currentIndex = 0;
  String _comecioName = "Carregant...";
  String? _logoUrl;
  List<String> _associacioIds = [];

  @override
  void initState() {
    super.initState();
    _loadComercData();
  }

  Future<void> _loadComercData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final doc = await FirebaseFirestore.instance
          .collection("comercos")
          .doc(user.uid)
          .get();

      if (doc.exists) {
        setState(() {
          _comecioName = doc.data()?['nom'] ?? 'Comerç';
          _logoUrl = doc.data()?['logo_url'];
          _associacioIds = List<String>.from(doc.data()?['associacio_ids'] ?? []);
        });
      }
    }
  }

  List<Widget> get _screens => [
        ComercDashboardScreen(
          comecioName: _comecioName,
          logoUrl: _logoUrl,
          associacioIds: _associacioIds,
          onProductsPressed: () {
            setState(() {
              _currentIndex = 1;
            });
          },
        ),
        const ComercProductsScreen(),
        const ComercAssociationsScreen(),
        const ComercReviewsScreen(),
        const ComercProfileScreen(),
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
            icon: _buildNavIcon(Icons.shopping_bag, 1),
            label: '',
          ),
          BottomNavigationBarItem(
            icon: _buildNavIcon(Icons.link, 2),
            label: '',
          ),
          BottomNavigationBarItem(
            icon: _buildNavIcon(Icons.comment, 3),
            label: '',
          ),
          BottomNavigationBarItem(
            icon: _buildNavIcon(Icons.person, 4),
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
