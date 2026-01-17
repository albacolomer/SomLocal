import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:somlocal/utils/colors.dart';
import 'package:somlocal/utils/constants.dart';
import 'package:somlocal/models/review.dart';
import 'package:somlocal/services/review_service.dart';

enum StarFilter {
  all,
  five,
  four,
  three,
  two,
  one,
}

class ComercPublicReviewsScreen extends StatefulWidget {
  final String comercioId;

  const ComercPublicReviewsScreen({
    super.key,
    required this.comercioId,
  });

  @override
  State<ComercPublicReviewsScreen> createState() =>
      _ComercPublicReviewsScreenState();
}

class _ComercPublicReviewsScreenState
    extends State<ComercPublicReviewsScreen> {
  List<Review> _allReviews = [];
  List<Review> _filteredReviews = [];
  bool _loading = true;
  StarFilter _starFilter = StarFilter.all;
  double? _averageRating;
  int _totalReviews = 0;
  Map<int, int> _starCounts = {1: 0, 2: 0, 3: 0, 4: 0, 5: 0};

  @override
  void initState() {
    super.initState();
    _loadReviews();
  }

  Future<void> _loadReviews() async {
    setState(() => _loading = true);

    try {
      final reviews = await ReviewService().getComercioReviews(
        widget.comercioId,
        orderBy: 'timestamp',
      );

      final stats =
          await ReviewService().getComercioRatingStats(widget.comercioId);

      final starCounts = {1: 0, 2: 0, 3: 0, 4: 0, 5: 0};
      for (var review in reviews) {
        starCounts[review.rating] = (starCounts[review.rating] ?? 0) + 1;
      }

      if (mounted) {
        setState(() {
          _allReviews = reviews;
          _filteredReviews = reviews;
          _averageRating = stats['average'];
          _totalReviews = stats['total'];
          _starCounts = starCounts;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error carregant ressenyes: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  void _filterReviews(StarFilter filter) {
    setState(() {
      _starFilter = filter;

      switch (filter) {
        case StarFilter.all:
          _filteredReviews = _allReviews;
          break;
        case StarFilter.five:
          _filteredReviews = _allReviews.where((r) => r.rating == 5).toList();
          break;
        case StarFilter.four:
          _filteredReviews = _allReviews.where((r) => r.rating == 4).toList();
          break;
        case StarFilter.three:
          _filteredReviews = _allReviews.where((r) => r.rating == 3).toList();
          break;
        case StarFilter.two:
          _filteredReviews = _allReviews.where((r) => r.rating == 2).toList();
          break;
        case StarFilter.one:
          _filteredReviews = _allReviews.where((r) => r.rating == 1).toList();
          break;
      }
    });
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
          'RESSENYES',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (_totalReviews > 0) ...[
              Container(
                margin: const EdgeInsets.all(AppConstants.paddingLarge),
                padding: const EdgeInsets.all(AppConstants.paddingLarge),
                decoration: BoxDecoration(
                  color: AppColors.widgetSecondary,
                  borderRadius: BorderRadius.circular(
                    AppConstants.borderRadiusMedium,
                  ),
                ),
                child: Column(
                  children: [
                    RichText(
                      text: TextSpan(
                        children: [
                          TextSpan(
                            text: _averageRating!.toStringAsFixed(1),
                            style: const TextStyle(
                              fontSize: 48,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                          const TextSpan(
                            text: '/5',
                            style: TextStyle(
                              fontSize: 24,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(5, (index) {
                        if (index < _averageRating!.floor()) {
                          return const Icon(Icons.star,
                              color: AppColors.primary);
                        } else if (index < _averageRating!) {
                          return const Icon(Icons.star_half,
                              color: AppColors.primary);
                        } else {
                          return const Icon(Icons.star_border,
                              color: AppColors.primary);
                        }
                      }),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '[$_totalReviews]',
                      style: const TextStyle(fontSize: 16),
                    ),
                  ],
                ),
              ),
            ],

            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppConstants.paddingLarge,
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildFilterButton('Totes', StarFilter.all, _totalReviews),
                    const SizedBox(width: 8),
                    _buildFilterButton('5⭐', StarFilter.five, _starCounts[5] ?? 0),
                    const SizedBox(width: 8),
                    _buildFilterButton('4⭐', StarFilter.four, _starCounts[4] ?? 0),
                    const SizedBox(width: 8),
                    _buildFilterButton('3⭐', StarFilter.three, _starCounts[3] ?? 0),
                    const SizedBox(width: 8),
                    _buildFilterButton('2⭐', StarFilter.two, _starCounts[2] ?? 0),
                    const SizedBox(width: 8),
                    _buildFilterButton('1⭐', StarFilter.one, _starCounts[1] ?? 0),
                  ],
                ),
              ),
            ),

            const SizedBox(height: AppConstants.paddingMedium),

            Expanded(
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(color: AppColors.primary),
                    )
                  : _filteredReviews.isEmpty
                      ? _buildEmptyState()
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppConstants.paddingMedium,
                          ),
                          itemCount: _filteredReviews.length,
                          itemBuilder: (context, index) {
                            return _buildReviewCard(_filteredReviews[index]);
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterButton(String label, StarFilter filter, int count) {
    final isSelected = _starFilter == filter;
    return GestureDetector(
      onTap: () => _filterReviews(filter),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : AppColors.widgetSecondary,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          '$label ($count)',
          style: TextStyle(
            fontSize: 12,
            color: isSelected ? AppColors.white : AppColors.textPrimary,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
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
              Icons.rate_review_outlined,
              size: 80,
              color: AppColors.primary.withValues(alpha: 0.3),
            ),
            const SizedBox(height: 24),
            Text(
              _starFilter == StarFilter.all
                  ? 'Encara no hi ha cap ressenya'
                  : 'No hi ha ressenyes amb aquest filtre',
              style: const TextStyle(
                fontSize: 18,
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReviewCard(Review review) {
    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance
          .collection('clients')
          .doc(review.clientId)
          .get(),
      builder: (context, snapshot) {
        // Determinar si el client existeix
        final clientExists = snapshot.hasData && snapshot.data!.exists;
        final clientData = clientExists
            ? snapshot.data!.data() as Map<String, dynamic>?
            : null;

        // Si el client no existeix, mostrar "Usuari eliminat"
        String nom = 'Usuari';
        String cognoms = 'eliminat';
        String? fotoUrl;

        if (clientExists && clientData != null) {
          nom = clientData['nom'] ?? '';
          cognoms = clientData['cognoms'] ?? '';
          fotoUrl = clientData['foto_perfil_url'];
        }

        return Card(
          margin: const EdgeInsets.only(bottom: AppConstants.paddingMedium),
          elevation: 2,
          color: AppColors.background,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppConstants.paddingMedium),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: AppColors.primary.withValues(alpha: 0.2),
                      backgroundImage:
                          fotoUrl != null && fotoUrl.isNotEmpty
                              ? NetworkImage(fotoUrl)
                              : null,
                      child: fotoUrl == null || fotoUrl.isEmpty
                          ? const Icon(
                              Icons.person,
                              color: AppColors.primary,
                            )
                          : null,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$nom $cognoms',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            _formatDate(review.timestamp),
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textPrimary.withValues(alpha: 0.6),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                Row(
                  children: List.generate(5, (index) {
                    return Icon(
                      index < review.rating ? Icons.star : Icons.star_border,
                      color: AppColors.primary,
                      size: 20,
                    );
                  }),
                ),

                if (review.comentari != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    review.comentari!,
                    style: const TextStyle(fontSize: 14),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }
}
