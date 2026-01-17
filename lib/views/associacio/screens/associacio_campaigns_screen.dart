import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:somlocal/models/campaign.dart';
import 'package:somlocal/services/campaign_service.dart';
import 'package:somlocal/utils/colors.dart';
import 'package:somlocal/utils/constants.dart';

class AssociacioCampaignsScreen extends StatefulWidget {
  final String associacioId;
  final String? associacioNom;
  final String? associacioLogoUrl;

  const AssociacioCampaignsScreen({
    super.key,
    required this.associacioId,
    this.associacioNom,
    this.associacioLogoUrl,
  });

  @override
  State<AssociacioCampaignsScreen> createState() =>
      _AssociacioCampaignsScreenState();
}

class _AssociacioCampaignsScreenState extends State<AssociacioCampaignsScreen> {
  final CampaignService _campaignService = CampaignService();

  List<Campaign> _campaigns = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadCampaigns();
  }

  Future<void> _loadCampaigns() async {
    try {
      final campaigns =
          await _campaignService.getActiveCampaigns(widget.associacioId);

      // Sort by start date (newest first)
      campaigns.sort((a, b) {
        if (a.startDate == null && b.startDate == null) return 0;
        if (a.startDate == null) return 1;
        if (b.startDate == null) return -1;
        return b.startDate!.compareTo(a.startDate!);
      });

      if (mounted) {
        setState(() {
          _campaigns = campaigns;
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

  Widget _buildCampaignPost(Campaign campaign) {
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
          // Header with logo + name
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                // Logo circular
                CircleAvatar(
                  radius: 20,
                  backgroundImage: widget.associacioLogoUrl != null
                      ? NetworkImage(widget.associacioLogoUrl!)
                      : null,
                  backgroundColor: AppColors.primary.withValues(alpha: 0.2),
                  child: widget.associacioLogoUrl == null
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
                    widget.associacioNom ?? 'Associació',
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
              'No hi ha ofertes ni campanyes actives',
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
                  itemBuilder: (context, index) =>
                      _buildCampaignPost(_campaigns[index]),
                ),
    );
  }
}
