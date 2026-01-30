import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:somlocal/models/campaign.dart';
import 'package:somlocal/services/adhesion_service.dart';
import 'package:somlocal/services/campaign_service.dart';
import 'package:somlocal/utils/colors.dart';
import 'package:somlocal/utils/constants.dart';
import 'package:somlocal/views/associacio/screens/associacio_public_profile_screen.dart';

class ComercCampaignsScreen extends StatefulWidget {
  final String comercioId;

  const ComercCampaignsScreen({
    super.key,
    required this.comercioId,
  });

  @override
  State<ComercCampaignsScreen> createState() => _ComercCampaignsScreenState();
}

class _ComercCampaignsScreenState extends State<ComercCampaignsScreen> {
  final CampaignService _campaignService = CampaignService();
  final AdhesionService _adhesionService = AdhesionService();

  List<String> _associacioIds = [];
  List<Campaign> _campaigns = [];
  Map<String, Map<String, dynamic>> _associacionsData = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadCampaigns();
  }

  Future<void> _loadCampaigns() async {
    try {
      // Obtenir IDs d'associacions aprovades des d'adhesions (dades en viu)
      final approvedIds = await _adhesionService
          .getComercioApprovedAssociacioIds(widget.comercioId);
      _associacioIds = approvedIds.toList();

      if (_associacioIds.isEmpty) {
        setState(() => _loading = false);
        return;
      }

      // Load campaigns from all associated associations
      final List<Campaign> allCampaigns = [];
      final Map<String, Map<String, dynamic>> associacionsData = {};

      for (final associacioId in _associacioIds) {
        // Load association data
        final assocDoc = await FirebaseFirestore.instance
            .collection('associacions')
            .doc(associacioId)
            .get();

        if (assocDoc.exists && assocDoc.data() != null) {
          associacionsData[associacioId] = assocDoc.data()!;
        }

        // Load active campaigns for this association
        final campaigns = await _campaignService.getActiveCampaigns(associacioId);
        allCampaigns.addAll(campaigns);
      }

      // Sort by start date (newest first)
      allCampaigns.sort((a, b) {
        if (a.startDate == null && b.startDate == null) return 0;
        if (a.startDate == null) return 1;
        if (b.startDate == null) return -1;
        return b.startDate!.compareTo(a.startDate!);
      });

      if (mounted) {
        setState(() {
          _campaigns = allCampaigns;
          _associacionsData = associacionsData;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error carregant campanyes: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  void _navigateToAssociacioProfile(String associacioId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AssociacioPublicProfileScreen(
          associacioId: associacioId,
        ),
      ),
    );
  }

  Widget _buildCampaignPost(Campaign campaign) {
    final assocData = _associacionsData[campaign.associacioId];
    final dateFormat = DateFormat('dd/MM/yyyy');

    return Card(
      margin: const EdgeInsets.only(
        left: AppConstants.paddingMedium,
        right: AppConstants.paddingMedium,
        bottom: AppConstants.paddingMedium,
      ),
      elevation: 2,
      color: AppColors.background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with logo + name (clickable)
          InkWell(
            onTap: () => _navigateToAssociacioProfile(campaign.associacioId),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  // Logo circular
                  CircleAvatar(
                    radius: 20,
                    backgroundImage: assocData?['logo_url'] != null
                        ? NetworkImage(assocData!['logo_url'])
                        : null,
                    backgroundColor: AppColors.primary.withValues(alpha: 0.2),
                    child: assocData?['logo_url'] == null
                        ? Icon(
                            Icons.groups,
                            color: AppColors.primary.withValues(alpha: 0.6),
                          )
                        : null,
                  ),
                  const SizedBox(width: 12),
                  // Association name
                  Expanded(
                    child: Text(
                      assocData?['nom'] ?? 'Associació',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Banner image (full width)
          if (campaign.bannerUrl != null && campaign.bannerUrl!.isNotEmpty)
            Image.network(
              campaign.bannerUrl!,
              width: double.infinity,
              height: 250,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  height: 250,
                  color: AppColors.widgetSecondary,
                  child: Icon(
                    Icons.campaign,
                    size: 80,
                    color: AppColors.primary.withValues(alpha: 0.3),
                  ),
                );
              },
            ),

          // Description and dates
          Padding(
            padding: const EdgeInsets.all(AppConstants.paddingMedium),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Description
                if (campaign.description != null &&
                    campaign.description!.isNotEmpty)
                  Text(
                    campaign.description!,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textPrimary,
                    ),
                  ),
                if (campaign.description != null &&
                    campaign.description!.isNotEmpty &&
                    campaign.startDate != null &&
                    campaign.endDate != null)
                  const SizedBox(height: 8),
                // Dates
                if (campaign.startDate != null && campaign.endDate != null)
                  Row(
                    children: [
                      const Icon(
                        Icons.calendar_today,
                        size: 14,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${dateFormat.format(campaign.startDate!)} - ${dateFormat.format(campaign.endDate!)}',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textPrimary.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.paddingLarge),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.campaign_outlined,
              size: 80,
              color: AppColors.textPrimary.withValues(alpha: 0.3),
            ),
            const SizedBox(height: 16),
            Text(
              _associacioIds.isEmpty
                  ? 'Aquest comerç no pertany a cap associació'
                  : 'No hi ha ofertes ni campanyes actives',
              style: TextStyle(
                fontSize: 16,
                color: AppColors.textPrimary.withValues(alpha: 0.6),
              ),
              textAlign: TextAlign.center,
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
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'OFERTES I CAMPANYES',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          : _campaigns.isEmpty
              ? _buildEmptyState()
              : ListView.builder(
                  padding: const EdgeInsets.only(top: AppConstants.paddingMedium),
                  itemCount: _campaigns.length,
                  itemBuilder: (context, index) => _buildCampaignPost(_campaigns[index]),
                ),
    );
  }
}
