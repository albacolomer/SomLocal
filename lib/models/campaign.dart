import 'package:cloud_firestore/cloud_firestore.dart';

class Campaign {
  final String id;
  final String associacioId;
  final String? description;
  final String? bannerUrl;
  final DateTime? startDate;
  final DateTime? endDate;
  final String status; // active, draft, expired
  final DateTime createdAt;

  Campaign({
    required this.id,
    required this.associacioId,
    this.description,
    this.bannerUrl,
    this.startDate,
    this.endDate,
    required this.status,
    required this.createdAt,
  });

  factory Campaign.fromFirestore(String id, Map<String, dynamic> data) {
    return Campaign(
      id: id,
      associacioId: data['associacioId'] as String,
      description: data['description'] as String?,
      bannerUrl: data['bannerUrl'] as String?,
      startDate: data['startDate'] != null
          ? (data['startDate'] as Timestamp).toDate()
          : null,
      endDate: data['endDate'] != null
          ? (data['endDate'] as Timestamp).toDate()
          : null,
      status: data['status'] as String? ?? 'draft',
      createdAt: (data['createdAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'associacioId': associacioId,
      'description': description,
      'bannerUrl': bannerUrl,
      'startDate': startDate,
      'endDate': endDate,
      'status': status,
      'createdAt': createdAt,
    };
  }

  /// Calcula l'estat actual de la campanya basant-se en les dates
  /// Retorna: 'esborrany', 'programades', 'actives', o 'agotades'
  static String calculateStatus(DateTime? startDate, DateTime? endDate) {
    // Si no hi ha dates, és un esborrany
    if (startDate == null || endDate == null) {
      return 'esborrany';
    }

    final now = DateTime.now();

    // Si encara no ha començat
    if (now.isBefore(startDate)) {
      return 'programades';
    }

    // Si ha acabat
    if (now.isAfter(endDate)) {
      return 'agotades';
    }

    // Si està entre les dates d'inici i fi
    return 'actives';
  }

  /// Getter que retorna l'estat calculat en temps real
  String get currentStatus => calculateStatus(startDate, endDate);
}
