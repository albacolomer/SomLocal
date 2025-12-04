import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';

class StorageService {
  final _storage = FirebaseStorage.instance;

  /// Uploads a commerce logo to Firebase Storage
  /// Returns the download URL of the uploaded image
  Future<String> uploadComercLogo(File file, String uid) async {
    try {
      final ref = _storage.ref().child('comercos/$uid/logo.jpg');
      final uploadTask = await ref.putFile(file);
      final downloadUrl = await uploadTask.ref.getDownloadURL();
      return downloadUrl;
    } catch (e) {
      throw Exception('Error pujant el logo: $e');
    }
  }

  /// Deletes a commerce logo from Firebase Storage
  Future<void> deleteComercLogo(String uid) async {
    try {
      final ref = _storage.ref().child('comercos/$uid/logo.jpg');
      await ref.delete();
    } catch (e) {
      throw Exception('Error eliminant el logo: $e');
    }
  }
}
