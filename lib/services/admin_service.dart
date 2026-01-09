import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:somlocal/services/geocoding_service.dart';

class AdminService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // ========== DASHBOARD STATS ==========
  Future<Map<String, int>> getDashboardStats() async {
    final clientsCount = (await _firestore.collection('clients').get()).size;
    final comerciosCount = (await _firestore.collection('comercos').get()).size;
    final associationsCount =
        (await _firestore.collection('associacions').get()).size;

    return {
      'clients': clientsCount,
      'comercios': comerciosCount,
      'associations': associationsCount,
      'total': clientsCount + comerciosCount + associationsCount,
    };
  }

  // ========== CLIENT OPERATIONS ==========
  Future<List<Map<String, dynamic>>> getAllClients() async {
    final snapshot = await _firestore.collection('clients').get();
    return snapshot.docs
        .map((doc) => {'uid': doc.id, ...doc.data()})
        .toList();
  }

  Future<void> createClient({
    required String nom,
    required String cognoms,
    required String email,
    required String password,
    String? fotoPerfilUrl,
  }) async {
    // Create Firebase Auth user
    final userCredential = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

    final uid = userCredential.user!.uid;

    // Create Firestore document
    await _firestore.collection('clients').doc(uid).set({
      'nom': nom,
      'cognoms': cognoms,
      'email': email,
      'rol': 'client',
      'data_registre': FieldValue.serverTimestamp(),
      'foto_perfil_url': fotoPerfilUrl,
      'blocked': false,
    });

    // Sign out the newly created user so admin stays logged in
    await _auth.signOut();
  }

  Future<void> updateClient(String uid, Map<String, dynamic> data) async {
    await _firestore.collection('clients').doc(uid).update(data);
  }

  Future<void> deleteClient(String uid) async {
    // Delete related data in cascade
    // Delete reviews created by this client
    final reviews = await _firestore
        .collection('reviews')
        .where('clientId', isEqualTo: uid)
        .get();
    for (var doc in reviews.docs) {
      await doc.reference.delete();
    }

    // Delete favorites (if collection exists)
    final favorites = await _firestore
        .collection('favorites')
        .where('clientId', isEqualTo: uid)
        .get();
    for (var doc in favorites.docs) {
      await doc.reference.delete();
    }

    // Delete the client document
    await _firestore.collection('clients').doc(uid).delete();
  }

  Future<void> toggleClientBlock(String uid, bool blocked) async {
    await _firestore.collection('clients').doc(uid).update({
      'blocked': blocked,
    });
  }

  // ========== COMERCIO OPERATIONS ==========
  Future<List<Map<String, dynamic>>> getAllComercios() async {
    final snapshot = await _firestore.collection('comercos').get();
    return snapshot.docs
        .map((doc) => {'uid': doc.id, ...doc.data()})
        .toList();
  }

  Future<void> createComercio({
    required String nom,
    required String email,
    required String password,
    required String categoria,
    required String adreca,
    required String telefon,
    String? whatsapp,
    String? instagram,
    String? descripcio,
    String? logoUrl,
  }) async {
    // Create Firebase Auth user
    final userCredential = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

    final uid = userCredential.user!.uid;

    // Create Firestore document
    await _firestore.collection('comercos').doc(uid).set({
      'nom': nom,
      'categoria': categoria,
      'adreca': adreca,
      'email': email,
      'telefon': telefon,
      'whatsapp': whatsapp ?? '',
      'instagram': instagram ?? '',
      'descripcio': descripcio ?? '',
      'logo_url': logoUrl,
      'horarios': {},
      'ultima_actualizacio': FieldValue.serverTimestamp(),
      'blocked': false,
    });

    // Geocodificar l'adreça en background
    try {
      await GeocodingService().geocodeComercio(uid, adreca);
    } catch (e) {
      print('Error geocodificant comerç nou: $e');
      // No throw - el comerç s'ha creat correctament encara que falli la geocodificació
    }

    // Sign out the newly created user
    await _auth.signOut();
  }

  Future<void> updateComercio(String uid, Map<String, dynamic> data) async {
    data['ultima_actualizacio'] = FieldValue.serverTimestamp();
    await _firestore.collection('comercos').doc(uid).update(data);
  }

  Future<void> deleteComercio(String uid) async {
    // Delete products
    final products = await _firestore
        .collection('products')
        .where('comercioId', isEqualTo: uid)
        .get();
    for (var doc in products.docs) {
      await doc.reference.delete();
    }

    // Delete adhesions
    final adhesions = await _firestore
        .collection('adhesions')
        .where('comercioId', isEqualTo: uid)
        .get();
    for (var doc in adhesions.docs) {
      await doc.reference.delete();
    }

    // Delete reviews about this comercio
    final reviews = await _firestore
        .collection('reviews')
        .where('comercioId', isEqualTo: uid)
        .get();
    for (var doc in reviews.docs) {
      await doc.reference.delete();
    }

    // Delete campaigns associated with this comercio (if any)
    final campaigns = await _firestore
        .collection('campaigns')
        .where('comercioId', isEqualTo: uid)
        .get();
    for (var doc in campaigns.docs) {
      await doc.reference.delete();
    }

    // Delete the comercio document
    await _firestore.collection('comercos').doc(uid).delete();
  }

  Future<void> toggleComercioBlock(String uid, bool blocked) async {
    await _firestore.collection('comercos').doc(uid).update({
      'blocked': blocked,
    });
  }

  // ========== ASSOCIATION OPERATIONS ==========
  Future<List<Map<String, dynamic>>> getAllAssociations() async {
    final snapshot = await _firestore.collection('associacions').get();
    return snapshot.docs
        .map((doc) => {'uid': doc.id, ...doc.data()})
        .toList();
  }

  Future<void> createAssociation({
    required String nom,
    required String email,
    required String password,
    required String categoria,
    required String municipi,
    required String telefon,
    String? whatsapp,
    String? instagram,
    String? descripcio,
    String? logoUrl,
  }) async {
    // Create Firebase Auth user
    final userCredential = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

    final uid = userCredential.user!.uid;

    // Create Firestore document
    await _firestore.collection('associacions').doc(uid).set({
      'nom': nom,
      'categoria': categoria,
      'municipi': municipi,
      'descripcio': descripcio ?? '',
      'email': email,
      'telefon': telefon,
      'whatsapp': whatsapp ?? '',
      'instagram': instagram ?? '',
      'logo_url': logoUrl,
      'blocked': false,
    });

    // Sign out the newly created user
    await _auth.signOut();
  }

  Future<void> updateAssociation(String uid, Map<String, dynamic> data) async {
    await _firestore.collection('associacions').doc(uid).update(data);
  }

  Future<void> deleteAssociation(String uid) async {
    // Delete campaigns
    final campaigns = await _firestore
        .collection('campaigns')
        .where('associacioId', isEqualTo: uid)
        .get();
    for (var doc in campaigns.docs) {
      await doc.reference.delete();
    }

    // Delete adhesions
    final adhesions = await _firestore
        .collection('adhesions')
        .where('associacioId', isEqualTo: uid)
        .get();
    for (var doc in adhesions.docs) {
      await doc.reference.delete();
    }

    // Delete the association document
    await _firestore.collection('associacions').doc(uid).delete();
  }

  Future<void> toggleAssociationBlock(String uid, bool blocked) async {
    await _firestore.collection('associacions').doc(uid).update({
      'blocked': blocked,
    });
  }
}
