import 'package:cloud_firestore/cloud_firestore.dart';

class Adhesion {
  final String id;
  final String comercioId;
  final String associacioId;
  final String status;
  final String initiatedBy;
  final DateTime requestDate;
  final DateTime? responseDate;

  // Denormalized commerce data
  final String comercioNom;
  final String comercioCategoria;
  final String? comercioLogoUrl;
  final String comercioAdreca;

  // Denormalized association data
  final String associacioNom;
  final String associacioMunicipi;
  final String? associacioLogoUrl;

  Adhesion({
    required this.id,
    required this.comercioId,
    required this.associacioId,
    required this.status,
    required this.initiatedBy,
    required this.requestDate,
    this.responseDate,
    required this.comercioNom,
    required this.comercioCategoria,
    this.comercioLogoUrl,
    required this.comercioAdreca,
    required this.associacioNom,
    required this.associacioMunicipi,
    this.associacioLogoUrl,
  });

  factory Adhesion.fromFirestore(String id, Map<String, dynamic> data) {
    return Adhesion(
      id: id,
      comercioId: data['comercioId'] as String,
      associacioId: data['associacioId'] as String,
      status: data['status'] as String,
      initiatedBy: data['initiatedBy'] as String,
      requestDate: (data['requestDate'] as Timestamp).toDate(),
      responseDate: data['responseDate'] != null
          ? (data['responseDate'] as Timestamp).toDate()
          : null,
      comercioNom: data['comercioNom'] as String,
      comercioCategoria: data['comercioCategoria'] as String,
      comercioLogoUrl: data['comercioLogoUrl'] as String?,
      comercioAdreca: data['comercioAdreca'] as String,
      associacioNom: data['associacioNom'] as String,
      associacioMunicipi: data['associacioMunicipi'] as String,
      associacioLogoUrl: data['associacioLogoUrl'] as String?,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'comercioId': comercioId,
      'associacioId': associacioId,
      'status': status,
      'initiatedBy': initiatedBy,
      'requestDate': Timestamp.fromDate(requestDate),
      'responseDate': responseDate != null
          ? Timestamp.fromDate(responseDate!)
          : null,
      'comercioNom': comercioNom,
      'comercioCategoria': comercioCategoria,
      'comercioLogoUrl': comercioLogoUrl,
      'comercioAdreca': comercioAdreca,
      'associacioNom': associacioNom,
      'associacioMunicipi': associacioMunicipi,
      'associacioLogoUrl': associacioLogoUrl,
    };
  }

  // Helper getters for UI
  bool get isPending => status.startsWith('pending_');
  bool get isApproved => status == 'approved';
  bool get isRejected => status == 'rejected';
}
