import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:somlocal/utils/colors.dart';
import 'package:somlocal/utils/constants.dart';
import 'package:somlocal/services/adhesion_service.dart';
import 'package:somlocal/models/adhesion.dart';
import 'package:somlocal/views/associacio/screens/associacio_comercios_screen.dart';
import 'package:somlocal/views/associacio/screens/associacio_my_comercios_screen.dart';
import 'package:somlocal/views/associacio/screens/add_campaign_screen.dart';
import 'package:somlocal/views/comerç/screens/comerc_public_profile_screen.dart';

class AssociacioHomeScreen extends StatefulWidget {
  const AssociacioHomeScreen({super.key});

  @override
  State<AssociacioHomeScreen> createState() => _AssociacioHomeScreenState();
}

class _AssociacioHomeScreenState extends State<AssociacioHomeScreen> {
  final AdhesionService _adhesionService = AdhesionService();

  List<Adhesion> _recentAdhesions = [];
  List<Adhesion> _pendingRequests = [];
  bool _loading = true;
  String? _associacioNom;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() => _loading = false);
      return;
    }

    try {
      // 1. Carregar dades de l'associació (nom)
      final assocDoc = await FirebaseFirestore.instance
          .collection('associacions')
          .doc(user.uid)
          .get();

      final assocData = assocDoc.data();

      // 2. Carregar adhesions aprovades
      final allApproved =
          await _adhesionService.getAssociacioApprovedAdhesions(user.uid);

      // 3. Filtrar per últim mes (client-side)
      final oneMonthAgo = DateTime.now().subtract(const Duration(days: 30));
      final recentAdhesions = allApproved
          .where((adhesion) =>
              adhesion.responseDate != null &&
              adhesion.responseDate!.isAfter(oneMonthAgo))
          .take(3) // Només els primers 3
          .toList();

      // 4. Comptar sol·licituds pendents
      final pending =
          await _adhesionService.getAssociacioPendingRequests(user.uid);

      if (mounted) {
        setState(() {
          _associacioNom = assocData?['nom'] ?? 'Associació';
          _recentAdhesions = recentAdhesions;
          _pendingRequests = pending;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error carregant dades: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  void _showPendingRequestsDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Sol·licituds pendents'),
            Text(
              ' (${_pendingRequests.length})',
              style: const TextStyle(
                fontSize: 18,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: _pendingRequests.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(20),
                  child: Text(
                    'No hi ha sol·licituds pendents',
                    textAlign: TextAlign.center,
                  ),
                )
              : ListView.builder(
                  shrinkWrap: true,
                  itemCount: _pendingRequests.length,
                  itemBuilder: (context, index) {
                    final request = _pendingRequests[index];
                    return _buildPendingRequestCard(request);
                  },
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tancar'),
          ),
        ],
      ),
    );
  }

  Widget _buildPendingRequestCard(Adhesion request) {
    final dateFormat = DateFormat('dd/MM/yyyy');

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    image: request.comercioLogoUrl != null
                        ? DecorationImage(
                            image: NetworkImage(request.comercioLogoUrl!),
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                  child: request.comercioLogoUrl == null
                      ? Icon(
                          Icons.store,
                          color: AppColors.primary.withValues(alpha: 0.5),
                        )
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        request.comercioNom,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        request.comercioAdreca,
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColors.textPrimary.withValues(alpha: 0.7),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        'Sol·licitat: ${dateFormat.format(request.requestDate)}',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textPrimary.withValues(alpha: 0.5),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _acceptRequest(request),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.white,
                    ),
                    child: const Text('Acceptar'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _declineRequest(request),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.error,
                      foregroundColor: AppColors.white,
                    ),
                    child: const Text('Rebutjar'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _acceptRequest(Adhesion request) async {
    try {
      await _adhesionService.approveAdhesion(request.id);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Sol·licitud acceptada'),
            backgroundColor: AppColors.primary,
          ),
        );
        _loadData();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _declineRequest(Adhesion request) async {
    try {
      await _adhesionService.rejectAdhesion(request.id);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Sol·licitud rebutjada'),
            backgroundColor: AppColors.error,
          ),
        );
        _loadData();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Widget _buildMainButtonsGrid() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppConstants.paddingLarge),
      child: GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: AppConstants.paddingMedium,
        crossAxisSpacing: AppConstants.paddingMedium,
        childAspectRatio: 1.2,  // Més petit (era 1.0)
        children: [
          _buildMainButton(
            icon: Icons.add_business,
            label: 'Afegir comerç',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const AssociacioComerciosScreen(
                    showBackButton: true,
                  ),
                ),
              ).then((_) => _loadData());
            },
          ),
          _buildMainButton(
            icon: Icons.campaign,
            label: 'Nova promo',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const AddCampaignScreen(),
                ),
              );
            },
          ),
          _buildMainButton(
            icon: Icons.shopping_cart,
            label: 'Els meus comerços',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const AssociacioMyComerciosScreen(),
                ),
              ).then((_) => _loadData());
            },
          ),
          _buildMainButton(
            icon: Icons.mail,
            label: 'Sol·licituds',
            onTap: _showPendingRequestsDialog,
            badge: _pendingRequests.isNotEmpty ? _pendingRequests.length : null,
          ),
        ],
      ),
    );
  }

  Widget _buildMainButton({
    required IconData icon,
    required String label,
    VoidCallback? onTap,
    bool isDisabled = false,
    int? badge,
  }) {
    return GestureDetector(
      onTap: isDisabled ? null : onTap,
      child: Container(
        decoration: BoxDecoration(
          color: isDisabled
              ? AppColors.widgetSecondary.withValues(alpha: 0.5)
              : AppColors.primary,
          borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
          boxShadow: isDisabled
              ? []
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
        ),
        child: Stack(
          children: [
            // Contingut principal
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    icon,
                    size: 48,
                    color: isDisabled
                        ? AppColors.textPrimary.withValues(alpha: 0.3)
                        : AppColors.white,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: isDisabled
                          ? AppColors.textPrimary.withValues(alpha: 0.3)
                          : AppColors.white,
                    ),
                  ),
                ],
              ),
            ),
            // Badge de notificacions
            if (badge != null)
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.error,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '$badge',
                    style: const TextStyle(
                      color: AppColors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentComerciosSection() {
    if (_recentAdhesions.isEmpty) {
      // Estat buit
      return Padding(
        padding:
            const EdgeInsets.symmetric(horizontal: AppConstants.paddingLarge),
        child: Container(
          padding: const EdgeInsets.all(AppConstants.paddingLarge),
          decoration: BoxDecoration(
            color: AppColors.widgetSecondary.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
          ),
          child: Column(
            children: [
              Icon(
                Icons.store_outlined,
                size: 48,
                color: AppColors.textPrimary.withValues(alpha: 0.3),
              ),
              const SizedBox(height: 12),
              Text(
                'No hi ha comerços adherits en l\'últim mes',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.textPrimary.withValues(alpha: 0.7),
                ),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const AssociacioComerciosScreen(
                        showBackButton: true,
                      ),
                    ),
                  ).then((_) => _loadData());
                },
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                ),
                child: const Text(
                  'Explora comerços',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Grid 3x1 amb comerços
    return Padding(
      padding:
          const EdgeInsets.symmetric(horizontal: AppConstants.paddingLarge),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Nous comerços adherits:',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: _recentAdhesions.map((adhesion) {
              return Expanded(
                child: GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ComercPublicProfileScreen(
                          comercioId: adhesion.comercioId,
                        ),
                      ),
                    );
                  },
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 40,
                        backgroundColor:
                            AppColors.primary.withValues(alpha: 0.2),
                        backgroundImage: adhesion.comercioLogoUrl != null
                            ? NetworkImage(adhesion.comercioLogoUrl!)
                            : null,
                        child: adhesion.comercioLogoUrl == null
                            ? Icon(
                                Icons.store,
                                size: 35,
                                color: AppColors.primary.withValues(alpha: 0.5),
                              )
                            : null,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        adhesion.comercioNom,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildCampanyesSection() {
    return Padding(
      padding:
          const EdgeInsets.symmetric(horizontal: AppConstants.paddingLarge),
      child: Container(
        padding: const EdgeInsets.all(AppConstants.paddingLarge * 1.5),
        decoration: BoxDecoration(
          color: AppColors.widgetSecondary,
          borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
          border: Border.all(
            color: AppColors.primary.withValues(alpha: 0.2),
            width: 1,
          ),
        ),
        child: Column(
          children: [
            Icon(
              Icons.construction,
              size: 56,
              color: AppColors.primary.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 16),
            const Text(
              'Funcionalitat per desenvolupar',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Les campanyes i promocions estaran disponibles properament',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textPrimary.withValues(alpha: 0.6),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                vertical: AppConstants.paddingLarge,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Títol
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppConstants.paddingLarge,
                    ),
                    child: Text(
                      _associacioNom?.toUpperCase() ?? 'ASSOCIACIÓ',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),

                  const SizedBox(height: AppConstants.paddingLarge),

                  // Grid 2x2 de botons
                  _buildMainButtonsGrid(),

                  const SizedBox(height: AppConstants.paddingLarge * 1.5),

                  // Secció comerços adherits recentment
                  _buildRecentComerciosSection(),

                  const SizedBox(height: AppConstants.paddingLarge * 1.5),

                  // Títol properes campanyes
                  const Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: AppConstants.paddingLarge,
                    ),
                    child: Text(
                      'Properes campanyes:',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Card de campanyes
                  _buildCampanyesSection(),

                  const SizedBox(height: AppConstants.paddingLarge),
                ],
              ),
            ),
    );
  }
}
