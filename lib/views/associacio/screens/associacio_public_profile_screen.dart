import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:somlocal/utils/colors.dart';
import 'package:somlocal/utils/constants.dart';
import 'package:somlocal/services/adhesion_service.dart';
import 'package:somlocal/models/adhesion.dart';
import 'package:somlocal/views/comerç/screens/comerc_public_profile_screen.dart';
import 'package:somlocal/views/associacio/screens/associacio_linked_comercios_screen.dart';
import 'package:somlocal/views/associacio/screens/associacio_campaigns_screen.dart';
import 'package:somlocal/widgets/adhesion_request_dialog.dart';

class AssociacioPublicProfileScreen extends StatefulWidget {
  final String associacioId;

  const AssociacioPublicProfileScreen({
    super.key,
    required this.associacioId,
  });

  @override
  State<AssociacioPublicProfileScreen> createState() =>
      _AssociacioPublicProfileScreenState();
}

class _AssociacioPublicProfileScreenState
    extends State<AssociacioPublicProfileScreen> {
  final AdhesionService _adhesionService = AdhesionService();

  Map<String, dynamic>? _associacioData;
  List<Adhesion> _linkedComercios = [];
  bool _loading = true;
  String? _adhesionStatus; // Estado de adhesión para comercio actual
  bool _isComercio = false; // Si el usuario actual es un comercio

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
      // 1. Cargar datos de la asociación
      final assocDoc = await FirebaseFirestore.instance
          .collection('associacions')
          .doc(widget.associacioId)
          .get();

      // 2. Verificar si el usuario es un comercio
      final comercioDoc = await FirebaseFirestore.instance
          .collection('comercos')
          .doc(user.uid)
          .get();

      final isComercio = comercioDoc.exists;

      // 3. Si es comercio, obtener estado de adhesión
      String? adhesionStatus;
      if (isComercio) {
        adhesionStatus = await _adhesionService.getAdhesionStatus(
          user.uid,
          widget.associacioId,
        );
      }

      // 4. Cargar comercios vinculados (aprobados)
      final linkedComercios = await _adhesionService
          .getAssociacioApprovedAdhesions(widget.associacioId);

      if (mounted) {
        setState(() {
          _associacioData = assocDoc.data();
          _isComercio = isComercio;
          _adhesionStatus = adhesionStatus;
          _linkedComercios = linkedComercios;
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

  Future<void> _handleAdhesionAction() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || !_isComercio) return;

    if (_adhesionStatus == null || _adhesionStatus == 'rejected') {
      // Solicitar adhesión
      await _requestAdhesion();
    } else if (_adhesionStatus == 'pending_from_associacio') {
      // Obrir diàleg directament
      await _showAdhesionDialog();
    }
    // Si es 'pending_from_comerc' o 'approved', no hacer nada (botón deshabilitado)
  }

  Future<void> _requestAdhesion() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      // Obtener datos del comercio
      final comercioDoc = await FirebaseFirestore.instance
          .collection('comercos')
          .doc(user.uid)
          .get();

      if (!comercioDoc.exists) return;

      final comercioData = comercioDoc.data()!;

      await _adhesionService.requestAdhesion(
        comercioId: user.uid,
        associacioId: widget.associacioId,
        comercioNom: comercioData['nom'] ?? '',
        comercioCategoria: comercioData['categoria'] ?? '',
        comercioLogoUrl: comercioData['logo_url'],
        comercioAdreca: comercioData['adreca'],
        associacioNom: _associacioData?['nom'] ?? '',
        associacioCategoria: _associacioData?['categoria'] ?? '',
        associacioLogoUrl: _associacioData?['logo_url'],
        associacioMunicipi: _associacioData?['municipi'],
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Sol·licitud enviada correctament'),
            backgroundColor: AppColors.primary,
          ),
        );

        // Recargar estado
        await _loadData();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error enviant sol·licitud: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _showAdhesionDialog() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || !_isComercio) return;

    try {
      final adhesion = await _adhesionService.getAdhesion(
        user.uid,
        widget.associacioId,
      );

      if (adhesion == null || !mounted) return;

      await AdhesionRequestDialog.show(
        context,
        adhesion,
        () => _loadData(),
      );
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

  void _navigateToCampaigns() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AssociacioCampaignsScreen(
          associacioId: widget.associacioId,
          associacioNom: _associacioData?['nom'],
          associacioLogoUrl: _associacioData?['logo_url'],
        ),
      ),
    );
  }

  void _showContactInfo(String type, String value, IconData icon, Color color) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.background,
        title: Row(
          children: [
            Icon(icon, color: color),
            const SizedBox(width: 8),
            Text(type),
          ],
        ),
        content: SelectableText(
          value,
          style: const TextStyle(fontSize: 18),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Tancar',
              style: TextStyle(color: AppColors.primary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContactIcon(
      IconData icon, Color color, String type, String? value) {
    if (value == null || value.isEmpty) return const SizedBox.shrink();

    return GestureDetector(
      onTap: () => _showContactInfo(type, value, icon, color),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Icon(icon, color: color, size: 32),
      ),
    );
  }

  Widget _buildAdhesionButton() {
    if (!_isComercio) return const SizedBox.shrink();

    String buttonText;
    bool buttonEnabled;
    Color buttonColor;
    VoidCallback? onPressed;
    bool showIcon = false;

    if (_adhesionStatus == null || _adhesionStatus == 'rejected') {
      buttonText = 'Sol·licitar adhesió';
      buttonEnabled = true;
      buttonColor = AppColors.primary;
      onPressed = _handleAdhesionAction;
    } else if (_adhesionStatus == 'pending_from_comerc') {
      buttonText = 'Sol·licitud enviada';
      buttonEnabled = false;
      buttonColor = AppColors.widgetSecondary;
      onPressed = null;
    } else if (_adhesionStatus == 'pending_from_associacio') {
      buttonText = 'Gestionar sol·licitud';
      buttonEnabled = true;
      buttonColor = Colors.green.withValues(alpha: 0.5);
      onPressed = _handleAdhesionAction;
    } else {
      // approved - COLOR VERD
      buttonText = 'Adherit';
      buttonEnabled = false;
      buttonColor = Colors.green;
      showIcon = true;
      onPressed = null;
    }

    return GestureDetector(
      onTap: buttonEnabled ? onPressed : null,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: buttonColor,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showIcon) ...[
              const Icon(Icons.link, size: 14, color: Colors.white),
              const SizedBox(width: 4),
            ],
            Text(
              buttonText,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompactComerciosSection() {
    final displayComercios = _linkedComercios.take(3).toList();
    final hasMore = _linkedComercios.length > 3;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppConstants.paddingLarge),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Comerços vinculats:',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),

          // Grid 3x1 amb logos circulars
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: displayComercios.map((adhesion) {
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
                      Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.2),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: CircleAvatar(
                          radius: 40,
                          backgroundColor: AppColors.primary.withValues(alpha: 0.2),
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
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),

          // Botó "Veure més" si hi ha més de 3
          if (hasMore) ...[
            const SizedBox(height: 16),
            Center(
              child: TextButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AssociacioLinkedComerciosScreen(
                        associacioId: widget.associacioId,
                      ),
                    ),
                  );
                },
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                ),
                child: Text(
                  'Veure més (${_linkedComercios.length} comerços)',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildComercioCard(Adhesion adhesion) {
    return Card(
      margin: const EdgeInsets.only(bottom: AppConstants.paddingMedium),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
      ),
      child: InkWell(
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
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.paddingMedium),
          child: Row(
            children: [
              // Logo del comercio
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.2),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                  image: adhesion.comercioLogoUrl != null
                      ? DecorationImage(
                          image: NetworkImage(adhesion.comercioLogoUrl!),
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
                child: adhesion.comercioLogoUrl == null
                    ? Icon(
                        Icons.store,
                        size: 30,
                        color: AppColors.primary.withValues(alpha: 0.5),
                      )
                    : null,
              ),

              const SizedBox(width: 16),

              // Nombre y categoría
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      adhesion.comercioNom,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      adhesion.comercioCategoria,
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.textPrimary.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
              ),

              const Icon(
                Icons.arrow_forward_ios,
                size: 16,
                color: AppColors.textPrimary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: CircularProgressIndicator(
            color: AppColors.primary,
          ),
        ),
      );
    }

    if (_associacioData == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.error_outline,
                  size: 64,
                  color: AppColors.error,
                ),
                const SizedBox(height: 16),
                const Text(
                  'No s\'ha pogut carregar l\'associació',
                  style: TextStyle(fontSize: 16),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.white,
                  ),
                  child: const Text('Tornar'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header with back button
              Padding(
                padding: const EdgeInsets.all(AppConstants.paddingMedium),
                child: IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => Navigator.pop(context),
                ),
              ),

              // Logo and main info
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: AppConstants.paddingLarge),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Logo
                    Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20),
                        image: _associacioData?['logo_url'] != null
                            ? DecorationImage(
                                image: NetworkImage(_associacioData!['logo_url']),
                                fit: BoxFit.cover,
                              )
                            : null,
                      ),
                      child: _associacioData?['logo_url'] == null
                          ? Icon(
                              Icons.groups,
                              size: 50,
                              color: AppColors.primary.withValues(alpha: 0.5),
                            )
                          : null,
                    ),

                    const SizedBox(width: 16),

                    // Name and category
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _associacioData?['nom'] ?? 'Sense nom',
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _associacioData?['categoria'] ?? 'Categoria',
                            style: TextStyle(
                              fontSize: 16,
                              color: AppColors.textPrimary.withValues(alpha: 0.7),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Botó d'adhesió (petit, alineat a dalt)
                    _buildAdhesionButton(),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Sector
              if (_associacioData?['categoria'] != null &&
                  (_associacioData?['categoria'] as String).isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppConstants.paddingLarge),
                  child: Row(
                    children: [
                      const Icon(Icons.category, size: 20),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          'Sector: ${_associacioData?['categoria']}',
                          style: const TextStyle(fontSize: 14),
                        ),
                      ),
                    ],
                  ),
                ),

              if (_associacioData?['categoria'] != null &&
                  (_associacioData?['categoria'] as String).isNotEmpty)
                const SizedBox(height: 12),

              // Municipi
              if (_associacioData?['municipi'] != null &&
                  (_associacioData?['municipi'] as String).isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppConstants.paddingLarge),
                  child: Row(
                    children: [
                      const Icon(Icons.location_on, size: 20),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          _associacioData?['municipi'],
                          style: const TextStyle(fontSize: 14),
                        ),
                      ),
                    ],
                  ),
                ),

              if (_associacioData?['municipi'] != null &&
                  (_associacioData?['municipi'] as String).isNotEmpty)
                const SizedBox(height: 24),

              // Add spacing if no sector or municipi
              if ((_associacioData?['categoria'] == null ||
                      (_associacioData?['categoria'] as String).isEmpty) &&
                  (_associacioData?['municipi'] == null ||
                      (_associacioData?['municipi'] as String).isEmpty))
                const SizedBox(height: 24),

              // Description
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: AppConstants.paddingLarge),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppConstants.paddingMedium),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius:
                        BorderRadius.circular(AppConstants.borderRadiusMedium),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Text(
                    _associacioData?['descripcio'] ?? 'Descripció...',
                    style: const TextStyle(fontSize: 14),
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Comercios vinculats section (compacte - 3 primers)
              if (_linkedComercios.isNotEmpty)
                _buildCompactComerciosSection(),

              const SizedBox(height: 24),

              // Ofertes i campanyes button
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: AppConstants.paddingLarge),
                child: GestureDetector(
                  onTap: () => _navigateToCampaigns(),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppConstants.paddingMedium,
                      vertical: AppConstants.paddingMedium,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius:
                          BorderRadius.circular(AppConstants.borderRadiusMedium),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.1),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Ofertes i campanyes',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Icon(Icons.arrow_forward_ios, size: 16),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Contacte's section
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: AppConstants.paddingLarge),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Contacte'ns:",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _buildContactIcon(
                          Icons.email,
                          Colors.red,
                          'Email',
                          _associacioData?['email'],
                        ),
                        const SizedBox(width: 12),
                        _buildContactIcon(
                          Icons.phone,
                          AppColors.textPrimary,
                          'Telèfon',
                          _associacioData?['telefon'],
                        ),
                        const SizedBox(width: 12),
                        _buildContactIcon(
                          FontAwesomeIcons.whatsapp,
                          Colors.green,
                          'WhatsApp',
                          _associacioData?['whatsapp'],
                        ),
                        const SizedBox(width: 12),
                        _buildContactIcon(
                          FontAwesomeIcons.instagram,
                          Colors.purple,
                          'Instagram',
                          _associacioData?['instagram'] != null &&
                                  _associacioData!['instagram'].toString().isNotEmpty
                              ? '@${_associacioData!['instagram']}'
                              : null,
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: AppConstants.paddingLarge),
            ],
          ),
        ),
      ),
    );
  }
}
