import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:somlocal/models/campaign.dart';
import 'package:somlocal/services/campaign_service.dart';
import 'package:somlocal/utils/colors.dart';
import 'package:somlocal/utils/constants.dart';
import 'package:somlocal/views/associacio/screens/add_campaign_screen.dart';
import 'package:somlocal/views/associacio/screens/edit_campaign_screen.dart';
import 'package:intl/intl.dart';

class AssociacioCampanyesScreen extends StatefulWidget {
  const AssociacioCampanyesScreen({super.key});

  @override
  State<AssociacioCampanyesScreen> createState() =>
      _AssociacioCampanyesScreenState();
}

class _AssociacioCampanyesScreenState
    extends State<AssociacioCampanyesScreen> {
  final CampaignService _campaignService = CampaignService();
  List<Campaign> _campaigns = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadCampaigns();
  }

  Future<void> _loadCampaigns() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() => _loading = false);
      return;
    }

    try {
      final campaigns =
          await _campaignService.getAssociacioCampaigns(user.uid);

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

  Future<void> _deleteCampaign(String campaignId) async {
    try {
      await _campaignService.deleteCampaign(campaignId);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Campanya eliminada'),
            backgroundColor: AppColors.primary,
          ),
        );
        _loadCampaigns();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error eliminant campanya: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  void _showDeleteConfirmation(Campaign campaign) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar campanya'),
        content: const Text('Estàs segur que vols eliminar aquesta campanya?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel·lar'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _deleteCampaign(campaign.id);
            },
            style: TextButton.styleFrom(
              foregroundColor: AppColors.error,
            ),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.paddingLarge * 2),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.campaign_outlined,
              size: 80,
              color: AppColors.textPrimary.withValues(alpha: 0.3),
            ),
            const SizedBox(height: AppConstants.paddingMedium),
            Text(
              'Encara no tens cap campanya',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: AppColors.textPrimary.withValues(alpha: 0.6),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCampaignCard(Campaign campaign) {
    final dateFormat = DateFormat('dd/MM/yyyy');

    return Card(
      margin: const EdgeInsets.symmetric(
        horizontal: AppConstants.paddingMedium,
        vertical: 6,
      ),
      child: InkWell(
        onTap: () => _showCampaignDetails(campaign),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.paddingMedium),
          child: Row(
            children: [
            // Banner thumbnail
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: AppColors.widgetSecondary,
                borderRadius: BorderRadius.circular(8),
                image: campaign.bannerUrl != null && campaign.bannerUrl!.isNotEmpty
                    ? DecorationImage(
                        image: NetworkImage(campaign.bannerUrl!),
                        fit: BoxFit.cover,
                      )
                    : null,
              ),
              child: campaign.bannerUrl == null || campaign.bannerUrl!.isEmpty
                  ? Icon(
                      Icons.campaign,
                      size: 40,
                      color: AppColors.primary.withValues(alpha: 0.5),
                    )
                  : null,
            ),
            const SizedBox(width: AppConstants.paddingMedium),
            // Campaign info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (campaign.description != null &&
                      campaign.description!.isNotEmpty)
                    Text(
                      campaign.description!,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  if (campaign.description == null ||
                      campaign.description!.isEmpty)
                    Text(
                      'Sense descripció',
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.textPrimary.withValues(alpha: 0.5),
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  const SizedBox(height: 4),
                  if (campaign.startDate != null && campaign.endDate != null)
                    Row(
                      children: [
                        const Icon(Icons.calendar_today, size: 12),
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
                  const SizedBox(height: 4),
                  // Status indicator
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: _getStatusColor(campaign.currentStatus).withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      _getStatusText(campaign.currentStatus),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: _getStatusColor(campaign.currentStatus),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Action buttons
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'edit') {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => EditCampaignScreen(campaign: campaign),
                    ),
                  ).then((_) => _loadCampaigns());
                } else if (value == 'delete') {
                  _showDeleteConfirmation(campaign);
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      Icon(Icons.edit, color: AppColors.primary),
                      SizedBox(width: 8),
                      Text('Editar'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete, color: AppColors.error),
                      SizedBox(width: 8),
                      Text('Eliminar'),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
        ),
      ),
    );
  }

  void _showCampaignDetails(Campaign campaign) {
    final dateFormat = DateFormat('dd/MM/yyyy');

    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Close button
            Align(
              alignment: Alignment.topLeft,
              child: IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
                padding: const EdgeInsets.all(16),
              ),
            ),
            // Title
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                campaign.description != null && campaign.description!.isNotEmpty
                    ? campaign.description!
                    : 'Nom promo',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 20),
            // Banner
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Container(
                width: double.infinity,
                height: 200,
                decoration: BoxDecoration(
                  color: AppColors.widgetSecondary,
                  borderRadius: BorderRadius.circular(12),
                  image: campaign.bannerUrl != null && campaign.bannerUrl!.isNotEmpty
                      ? DecorationImage(
                          image: NetworkImage(campaign.bannerUrl!),
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
                child: campaign.bannerUrl == null || campaign.bannerUrl!.isEmpty
                    ? Center(
                        child: Text(
                          'banner',
                          style: TextStyle(
                            fontSize: 16,
                            color: AppColors.textPrimary.withValues(alpha: 0.4),
                          ),
                        ),
                      )
                    : null,
              ),
            ),
            const SizedBox(height: 20),
            // Description
            if (campaign.description != null && campaign.description!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.widgetSecondary.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    campaign.description!,
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.textPrimary.withValues(alpha: 0.7),
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 20),
            // Dates
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  // Start date
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          'Inici',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textPrimary.withValues(alpha: 0.6),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          campaign.startDate != null
                              ? dateFormat.format(campaign.startDate!)
                              : '-',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // End date
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          'Fi',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textPrimary.withValues(alpha: 0.6),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          campaign.endDate != null
                              ? dateFormat.format(campaign.endDate!)
                              : '-',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            // Edit button
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(context); // Close dialog
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => EditCampaignScreen(campaign: campaign),
                      ),
                    ).then((_) => _loadCampaigns());
                  },
                  icon: const Icon(Icons.edit),
                  label: const Text('Editar promoció'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'programades':
        return Colors.orange;
      case 'actives':
        return Colors.green;
      case 'agotades':
        return AppColors.error;
      case 'esborrany':
        return AppColors.textPrimary.withValues(alpha: 0.5);
      default:
        return AppColors.textPrimary.withValues(alpha: 0.5);
    }
  }

  String _getStatusText(String status) {
    switch (status) {
      case 'programades':
        return 'Programada';
      case 'actives':
        return 'Activa';
      case 'agotades':
        return 'Agotada';
      case 'esborrany':
        return 'Esborrany';
      default:
        return 'Desconegut';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: const Text(
          'CAMPANYES I PROMOCIONS',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _campaigns.isEmpty
              ? _buildEmptyState()
              : ListView.builder(
                  padding:
                      const EdgeInsets.symmetric(vertical: AppConstants.paddingMedium),
                  itemCount: _campaigns.length,
                  itemBuilder: (context, index) {
                    return _buildCampaignCard(_campaigns[index]);
                  },
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const AddCampaignScreen(),
            ),
          ).then((_) => _loadCampaigns());
        },
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.add),
      ),
    );
  }
}
