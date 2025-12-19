import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:somlocal/models/review.dart';

class ReviewService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Afegir una nova ressenya
  Future<void> addReview(Review review) async {
    // Comprovar si ja existeix una ressenya d'aquest client per aquest comerç
    final existing = await getClientReviewForComercio(
      review.clientId,
      review.comercioId,
    );

    if (existing != null) {
      throw Exception('Ja has posat una ressenya a aquest comerç');
    }

    // Afegir la ressenya
    await _firestore.collection('reviews').add(review.toFirestore());
  }

  /// Obtenir la ressenya d'un client per un comerç específic
  Future<Review?> getClientReviewForComercio(
    String clientId,
    String comercioId,
  ) async {
    final snapshot = await _firestore
        .collection('reviews')
        .where('clientId', isEqualTo: clientId)
        .where('comercioId', isEqualTo: comercioId)
        .limit(1)
        .get();

    if (snapshot.docs.isEmpty) {
      return null;
    }

    final doc = snapshot.docs.first;
    return Review.fromFirestore(doc.id, doc.data());
  }

  /// Obtenir totes les ressenyes d'un comerç
  Future<List<Review>> getComercioReviews(
    String comercioId, {
    String orderBy = 'timestamp',
  }) async {
    Query query = _firestore
        .collection('reviews')
        .where('comercioId', isEqualTo: comercioId);

    // Ordenar per timestamp descendent per defecte
    query = query.orderBy(orderBy, descending: true);

    final snapshot = await query.get();

    return snapshot.docs
        .map((doc) => Review.fromFirestore(doc.id, doc.data() as Map<String, dynamic>))
        .toList();
  }

  /// Obtenir totes les ressenyes d'un client
  Future<List<Review>> getClientReviews(String clientId) async {
    final snapshot = await _firestore
        .collection('reviews')
        .where('clientId', isEqualTo: clientId)
        .orderBy('timestamp', descending: true)
        .get();

    return snapshot.docs
        .map((doc) => Review.fromFirestore(doc.id, doc.data()))
        .toList();
  }

  /// Calcular estadístiques de ressenyes d'un comerç
  Future<Map<String, dynamic>> getComercioRatingStats(
    String comercioId,
  ) async {
    final snapshot = await _firestore
        .collection('reviews')
        .where('comercioId', isEqualTo: comercioId)
        .get();

    if (snapshot.docs.isEmpty) {
      return {
        'average': null,
        'total': 0,
      };
    }

    int totalRating = 0;
    for (var doc in snapshot.docs) {
      totalRating += (doc.data()['rating'] as int);
    }

    final average = totalRating / snapshot.docs.length;

    return {
      'average': average,
      'total': snapshot.docs.length,
    };
  }
}
