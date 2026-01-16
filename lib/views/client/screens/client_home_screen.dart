import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:somlocal/models/campaign.dart';
import 'package:somlocal/services/campaign_service.dart';
import 'package:somlocal/utils/colors.dart';
import 'package:somlocal/utils/constants.dart';
import 'package:somlocal/views/associacio/screens/associacio_public_profile_screen.dart';

class ClientHomeScreen extends StatefulWidget {
  const ClientHomeScreen({super.key});

  @override
  State<ClientHomeScreen> createState() => _ClientHomeScreenState();
}

class _ClientHomeScreenState extends State<ClientHomeScreen> {
  final CampaignService _campaignService = CampaignService();

  String _clientName = '';
  List<Campaign> _campaigns = [];
  Map<String, Map<String, dynamic>> _associacionsData = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        if (mounted) {
          setState(() => _loading = false);
        }
        return;
      }

      // 1. Load client name
      final clientDoc = await FirebaseFirestore.instance
          .collection('clients')
          .doc(user.uid)
          .get();

      String clientName = '';
      if (clientDoc.exists) {
        final data = clientDoc.data();
        final nom = data?['nom'] ?? '';
        final cognoms = data?['cognoms'] ?? '';
        clientName = '$nom $cognoms'.trim();
      }

      // 2. Load all active campaigns
      final campaigns = await _campaignService.getAllActiveCampaigns();

      // 3. Extract unique association IDs
      final associacioIds = campaigns.map((c) => c.associacioId).toSet();

      // 4. Load association data
      final Map<String, Map<String, dynamic>> associacionsData = {};
      for (final id in associacioIds) {
        final assocDoc = await FirebaseFirestore.instance
            .collection('associacions')
            .doc(id)
            .get();

        if (assocDoc.exists && assocDoc.data() != null) {
          associacionsData[id] = assocDoc.data()!;
        }
      }

      if (mounted) {
        setState(() {
          _clientName = clientName;
          _campaigns = campaigns;
          _associacionsData = associacionsData;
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
              'No hi ha promocions actives',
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
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    return SafeArea(
      child: CustomScrollView(
        slivers: [
          // Header with greeting
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(AppConstants.paddingLarge),
              child: Text(
                _clientName.isNotEmpty ? 'Hola, $_clientName 👋' : 'Hola 👋',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ),

          // Section title
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppConstants.paddingLarge,
                vertical: 8,
              ),
              child: const Text(
                'PROMOCIONS',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                  letterSpacing: 1.2,
                ),
              ),
            ),
          ),

          // Campaign feed or empty state
          _campaigns.isEmpty
              ? SliverFillRemaining(
                  child: _buildEmptyState(),
                )
              : SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) => _buildCampaignPost(_campaigns[index]),
                    childCount: _campaigns.length,
                  ),
                ),
        ],
      ),
    );
  }
}
