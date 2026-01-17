import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:somlocal/utils/colors.dart';
import 'package:somlocal/utils/constants.dart';
import 'package:somlocal/models/review.dart';
import 'package:somlocal/services/review_service.dart';

enum ReviewSortOrder {
  recent, // Més recents primer
  highest, // Millor valoració primer
  lowest, // Pitjor valoració primer
}

class ComercReviewsScreen extends StatefulWidget {
  const ComercReviewsScreen({super.key});

  @override
  State<ComercReviewsScreen> createState() => _ComercReviewsScreenState();
}

class _ComercReviewsScreenState extends State<ComercReviewsScreen> {
  List<Review> _reviews = [];
  List<Review> _filteredReviews = [];
  bool _loading = true;
  ReviewSortOrder _sortOrder = ReviewSortOrder.recent;
  double? _averageRating;
  int _totalReviews = 0;

  @override
  void initState() {
    super.initState();
    _loadReviews();
  }

  Future<void> _loadReviews() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() => _loading = false);
      return;
    }

    setState(() => _loading = true);

    try {
      // Carregar ressenyes
      final reviews = await ReviewService().getComercioReviews(
        user.uid,
        orderBy: 'timestamp',
      );

      // Carregar stats
      final stats = await ReviewService().getComercioRatingStats(user.uid);

      if (mounted) {
        setState(() {
          _reviews = reviews;
          _filteredReviews = reviews;
          _averageRating = stats['average'];
          _totalReviews = stats['total'];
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

  void _sortReviews(ReviewSortOrder order) {
    setState(() {
      _sortOrder = order;

      switch (order) {
        case ReviewSortOrder.recent:
          _filteredReviews.sort((a, b) => b.timestamp.compareTo(a.timestamp));
          break;
        case ReviewSortOrder.highest:
          _filteredReviews.sort((a, b) => b.rating.compareTo(a.rating));
          break;
        case ReviewSortOrder.lowest:
          _filteredReviews.sort((a, b) => a.rating.compareTo(b.rating));
          break;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.all(AppConstants.paddingMedium),
              child: Row(
                children: const [
                  Text(
                    'RESSENYES',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),

            // Mitjana de ressenyes
            if (_totalReviews > 0) ...[
              Container(
                margin: const EdgeInsets.symmetric(
                  horizontal: AppConstants.paddingLarge,
                ),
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
              const SizedBox(height: AppConstants.paddingMedium),
            ],

            // Botons d'ordenació
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppConstants.paddingLarge,
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    const Text('Ordenar per: ', style: TextStyle(fontSize: 14)),
                    const SizedBox(width: 8),
                    _buildSortButton(
                      'Més recents',
                      ReviewSortOrder.recent,
                    ),
                    const SizedBox(width: 8),
                    _buildSortButton(
                      'Millors',
                      ReviewSortOrder.highest,
                    ),
                    const SizedBox(width: 8),
                    _buildSortButton(
                      'Pitjors',
                      ReviewSortOrder.lowest,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: AppConstants.paddingMedium),

            // Llista de ressenyes
            Expanded(
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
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

  Widget _buildSortButton(String label, ReviewSortOrder order) {
    final isSelected = _sortOrder == order;
    return GestureDetector(
      onTap: () => _sortReviews(order),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : AppColors.widgetSecondary,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          label,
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
            const Text(
              'Encara no tens cap ressenya',
              style: TextStyle(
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
                // Header amb avatar i nom del client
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

                // Estrelles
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
