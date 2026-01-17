import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:somlocal/models/campaign.dart';

class CampaignService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Create a new campaign
  Future<String> createCampaign(Campaign campaign) async {
    final docRef =
        await _firestore.collection('campaigns').add(campaign.toFirestore());
    return docRef.id;
  }

  // Update an existing campaign
  Future<void> updateCampaign(
      String campaignId, Map<String, dynamic> data) async {
    await _firestore.collection('campaigns').doc(campaignId).update(data);
  }

  // Delete a campaign
  Future<void> deleteCampaign(String campaignId) async {
    await _firestore.collection('campaigns').doc(campaignId).delete();
  }

  // Get all campaigns for a specific association
  Future<List<Campaign>> getAssociacioCampaigns(String associacioId) async {
    final snapshot = await _firestore
        .collection('campaigns')
        .where('associacioId', isEqualTo: associacioId)
        .orderBy('createdAt', descending: true)
        .get();

    return snapshot.docs
        .map((doc) => Campaign.fromFirestore(doc.id, doc.data()))
        .toList();
  }

  // Get only active campaigns for an association
  Future<List<Campaign>> getActiveCampaigns(String associacioId) async {
    final snapshot = await _firestore
        .collection('campaigns')
        .where('associacioId', isEqualTo: associacioId)
        .where('status', isEqualTo: 'actives')
        .orderBy('createdAt', descending: true)
        .get();

    return snapshot.docs
        .map((doc) => Campaign.fromFirestore(doc.id, doc.data()))
        .toList();
  }

  // Get a single campaign by ID
  Future<Campaign?> getCampaignById(String campaignId) async {
    final doc = await _firestore.collection('campaigns').doc(campaignId).get();

    if (doc.exists && doc.data() != null) {
      return Campaign.fromFirestore(doc.id, doc.data()!);
    }
    return null;
  }

  // Get all active campaigns from all associations
  Future<List<Campaign>> getAllActiveCampaigns() async {
    final snapshot = await _firestore
        .collection('campaigns')
        .orderBy('createdAt', descending: true)
        .get();

    // Filter for active campaigns client-side using currentStatus
    return snapshot.docs
        .map((doc) => Campaign.fromFirestore(doc.id, doc.data()))
        .where((c) => c.currentStatus == 'actives')
        .toList();
  }
}
