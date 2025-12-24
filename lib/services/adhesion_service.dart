import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:somlocal/models/adhesion.dart';

class AdhesionService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ============ CREATE REQUESTS ============

  /// Generic method to request adhesion with named parameters
  Future<void> requestAdhesion({
    required String comercioId,
    required String associacioId,
    required String comercioNom,
    required String comercioCategoria,
    String? comercioLogoUrl,
    String? comercioAdreca,
    required String associacioNom,
    required String associacioCategoria,
    String? associacioLogoUrl,
    String? associacioMunicipi,
  }) async {
    // Check for existing adhesion (any status)
    final existing = await _getExistingAdhesion(comercioId, associacioId);

    if (existing != null) {
      // If approved, don't allow re-request
      if (existing.isApproved) {
        throw Exception('Ja esteu adherits');
      }
      // If pending from association, auto-approve (both wanted to join)
      if (existing.status == 'pending_from_associacio') {
        await approveAdhesion(existing.id);
        return;
      }
      // If rejected or pending from commerce, overwrite with new request
      await _firestore.collection('adhesions').doc(existing.id).update({
        'status': 'pending_from_comerc',
        'initiatedBy': 'comerc',
        'requestDate': Timestamp.now(),
        'responseDate': null,
      });
      return;
    }

    // Create new adhesion request
    final adhesion = Adhesion(
      id: '', // Will be set by Firestore
      comercioId: comercioId,
      associacioId: associacioId,
      status: 'pending_from_comerc',
      initiatedBy: 'comerc',
      requestDate: DateTime.now(),
      comercioNom: comercioNom,
      comercioCategoria: comercioCategoria,
      comercioLogoUrl: comercioLogoUrl,
      comercioAdreca: comercioAdreca ?? '',
      associacioNom: associacioNom,
      associacioMunicipi: associacioMunicipi ?? '',
      associacioLogoUrl: associacioLogoUrl,
    );

    await _firestore.collection('adhesions').add(adhesion.toFirestore());
  }

  /// Commerce requests to join association
  Future<void> requestAdhesionFromComerce(
    String comercioId,
    Map<String, dynamic> comercioData,
    String associacioId,
    Map<String, dynamic> associacioData,
  ) async {
    // Check for existing adhesion (any status)
    final existing = await _getExistingAdhesion(comercioId, associacioId);

    if (existing != null) {
      // If approved, don't allow re-request
      if (existing.isApproved) {
        throw Exception('Ja esteu adherits a aquesta associació');
      }
      // If pending from association, auto-approve (both wanted to join)
      if (existing.status == 'pending_from_associacio') {
        await approveAdhesion(existing.id);
        return;
      }
      // If rejected or pending from commerce, overwrite with new request
      await _firestore.collection('adhesions').doc(existing.id).update({
        'status': 'pending_from_comerc',
        'initiatedBy': 'comerc',
        'requestDate': Timestamp.now(),
        'responseDate': null,
      });
      return;
    }

    // Create new adhesion request
    final adhesion = Adhesion(
      id: '', // Will be set by Firestore
      comercioId: comercioId,
      associacioId: associacioId,
      status: 'pending_from_comerc',
      initiatedBy: 'comerc',
      requestDate: DateTime.now(),
      comercioNom: comercioData['nom'] as String,
      comercioCategoria: comercioData['categoria'] as String,
      comercioLogoUrl: comercioData['logo_url'] as String?,
      comercioAdreca: comercioData['adreca'] as String,
      associacioNom: associacioData['nom'] as String,
      associacioMunicipi: associacioData['municipi'] as String,
      associacioLogoUrl: associacioData['logo_url'] as String?,
    );

    await _firestore.collection('adhesions').add(adhesion.toFirestore());
  }

  /// Association requests commerce to join
  Future<void> requestAdhesionFromAssociacio(
    String associacioId,
    Map<String, dynamic> associacioData,
    String comercioId,
    Map<String, dynamic> comercioData,
  ) async {
    // Check for existing adhesion
    final existing = await _getExistingAdhesion(comercioId, associacioId);

    if (existing != null) {
      if (existing.isApproved) {
        throw Exception('Aquest comerç ja està adherit');
      }
      // If pending from commerce, auto-approve
      if (existing.status == 'pending_from_comerc') {
        await approveAdhesion(existing.id);
        return;
      }
      // Overwrite rejected or existing pending
      await _firestore.collection('adhesions').doc(existing.id).update({
        'status': 'pending_from_associacio',
        'initiatedBy': 'associacio',
        'requestDate': Timestamp.now(),
        'responseDate': null,
      });
      return;
    }

    // Create new request
    final adhesion = Adhesion(
      id: '',
      comercioId: comercioId,
      associacioId: associacioId,
      status: 'pending_from_associacio',
      initiatedBy: 'associacio',
      requestDate: DateTime.now(),
      comercioNom: comercioData['nom'] as String,
      comercioCategoria: comercioData['categoria'] as String,
      comercioLogoUrl: comercioData['logo_url'] as String?,
      comercioAdreca: comercioData['adreca'] as String,
      associacioNom: associacioData['nom'] as String,
      associacioMunicipi: associacioData['municipi'] as String,
      associacioLogoUrl: associacioData['logo_url'] as String?,
    );

    await _firestore.collection('adhesions').add(adhesion.toFirestore());
  }

  // ============ APPROVE/REJECT ============

  Future<void> approveAdhesion(String adhesionId) async {
    await _firestore.collection('adhesions').doc(adhesionId).update({
      'status': 'approved',
      'responseDate': Timestamp.now(),
    });
  }

  Future<void> rejectAdhesion(String adhesionId) async {
    await _firestore.collection('adhesions').doc(adhesionId).update({
      'status': 'rejected',
      'responseDate': Timestamp.now(),
    });
  }

  /// Delete an adhesion completely from Firestore
  Future<void> deleteAdhesion(String adhesionId) async {
    await _firestore.collection('adhesions').doc(adhesionId).delete();
  }

  // ============ QUERY METHODS ============

  /// Get existing adhesion between commerce and association (any status)
  Future<Adhesion?> _getExistingAdhesion(
    String comercioId,
    String associacioId,
  ) async {
    final snapshot = await _firestore
        .collection('adhesions')
        .where('comercioId', isEqualTo: comercioId)
        .where('associacioId', isEqualTo: associacioId)
        .limit(1)
        .get();

    if (snapshot.docs.isEmpty) return null;

    final doc = snapshot.docs.first;
    return Adhesion.fromFirestore(doc.id, doc.data());
  }

  /// Get approved associations for a commerce
  Future<List<Adhesion>> getComercioApprovedAdhesions(
      String comercioId) async {
    final snapshot = await _firestore
        .collection('adhesions')
        .where('comercioId', isEqualTo: comercioId)
        .where('status', isEqualTo: 'approved')
        .orderBy('responseDate', descending: true)
        .get();

    return snapshot.docs
        .map((doc) => Adhesion.fromFirestore(doc.id, doc.data()))
        .toList();
  }

  /// Get approved commerces for an association
  Future<List<Adhesion>> getAssociacioApprovedAdhesions(
      String associacioId) async {
    final snapshot = await _firestore
        .collection('adhesions')
        .where('associacioId', isEqualTo: associacioId)
        .where('status', isEqualTo: 'approved')
        .orderBy('responseDate', descending: true)
        .get();

    return snapshot.docs
        .map((doc) => Adhesion.fromFirestore(doc.id, doc.data()))
        .toList();
  }

  /// Get pending requests received by commerce (association → commerce)
  Future<List<Adhesion>> getComercioPendingRequests(String comercioId) async {
    final snapshot = await _firestore
        .collection('adhesions')
        .where('comercioId', isEqualTo: comercioId)
        .where('status', isEqualTo: 'pending_from_associacio')
        .orderBy('requestDate', descending: true)
        .get();

    return snapshot.docs
        .map((doc) => Adhesion.fromFirestore(doc.id, doc.data()))
        .toList();
  }

  /// Get pending requests received by association (commerce → association)
  Future<List<Adhesion>> getAssociacioPendingRequests(
      String associacioId) async {
    final snapshot = await _firestore
        .collection('adhesions')
        .where('associacioId', isEqualTo: associacioId)
        .where('status', isEqualTo: 'pending_from_comerc')
        .orderBy('requestDate', descending: true)
        .get();

    return snapshot.docs
        .map((doc) => Adhesion.fromFirestore(doc.id, doc.data()))
        .toList();
  }

  /// Get all adhesions for a commerce (for filtering out in non-adhered list)
  Future<Set<String>> getComercioAssociacioIds(String comercioId) async {
    final snapshot = await _firestore
        .collection('adhesions')
        .where('comercioId', isEqualTo: comercioId)
        .get();

    return snapshot.docs
        .map((doc) => doc.data()['associacioId'] as String)
        .toSet();
  }

  /// Get all adhesions for an association (for filtering out in non-adhered list)
  Future<Set<String>> getAssociacioComercioIds(String associacioId) async {
    final snapshot = await _firestore
        .collection('adhesions')
        .where('associacioId', isEqualTo: associacioId)
        .get();

    return snapshot.docs
        .map((doc) => doc.data()['comercioId'] as String)
        .toSet();
  }

  /// Get ONLY approved association IDs for a commerce
  Future<Set<String>> getComercioApprovedAssociacioIds(
      String comercioId) async {
    final snapshot = await _firestore
        .collection('adhesions')
        .where('comercioId', isEqualTo: comercioId)
        .where('status', isEqualTo: 'approved')
        .get();

    return snapshot.docs
        .map((doc) => doc.data()['associacioId'] as String)
        .toSet();
  }

  /// Get ONLY approved commerce IDs for an association
  Future<Set<String>> getAssociacioApprovedComercioIds(
      String associacioId) async {
    final snapshot = await _firestore
        .collection('adhesions')
        .where('associacioId', isEqualTo: associacioId)
        .where('status', isEqualTo: 'approved')
        .get();

    return snapshot.docs
        .map((doc) => doc.data()['comercioId'] as String)
        .toSet();
  }

  /// Get adhesion status between commerce and association
  Future<String?> getAdhesionStatus(
      String comercioId, String associacioId) async {
    final existing = await _getExistingAdhesion(comercioId, associacioId);
    return existing?.status;
  }

  /// Get adhesion object between commerce and association
  Future<Adhesion?> getAdhesion(String comercioId, String associacioId) async {
    return await _getExistingAdhesion(comercioId, associacioId);
  }
}
