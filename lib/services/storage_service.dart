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

  /// Uploads a client profile photo to Firebase Storage
  /// Returns the download URL of the uploaded image
  Future<String> uploadClientFoto(File file, String uid) async {
    try {
      final ref = _storage.ref().child('clients/$uid/foto_perfil.jpg');
      final uploadTask = await ref.putFile(file);
      final downloadUrl = await uploadTask.ref.getDownloadURL();
      return downloadUrl;
    } catch (e) {
      throw Exception('Error pujant la foto de perfil: $e');
    }
  }

  /// Deletes a client profile photo from Firebase Storage
  Future<void> deleteClientFoto(String uid) async {
    try {
      final ref = _storage.ref().child('clients/$uid/foto_perfil.jpg');
      await ref.delete();
    } catch (e) {
      throw Exception('Error eliminant la foto de perfil: $e');
    }
  }

  /// Uploads an association logo to Firebase Storage
  /// Returns the download URL of the uploaded image
  Future<String> uploadAssociacioLogo(File file, String uid) async {
    try {
      final ref = _storage.ref().child('associacions/$uid/logo.jpg');
      final uploadTask = await ref.putFile(file);
      final downloadUrl = await uploadTask.ref.getDownloadURL();
      return downloadUrl;
    } catch (e) {
      throw Exception('Error pujant el logo: $e');
    }
  }

  /// Deletes an association logo from Firebase Storage
  Future<void> deleteAssociacioLogo(String uid) async {
    try {
      final ref = _storage.ref().child('associacions/$uid/logo.jpg');
      await ref.delete();
    } catch (e) {
      throw Exception('Error eliminant el logo: $e');
    }
  }

  /// Uploads a product image to Firebase Storage
  /// Returns the download URL of the uploaded image
  Future<String> uploadProductImage(File file, String uid, String productId) async {
    try {
      final ref = _storage.ref().child('comercos/$uid/products/$productId/image.jpg');
      final uploadTask = await ref.putFile(file);
      final downloadUrl = await uploadTask.ref.getDownloadURL();
      return downloadUrl;
    } catch (e) {
      throw Exception('Error pujant la imatge del producte: $e');
    }
  }

  /// Deletes a product image from Firebase Storage
  Future<void> deleteProductImage(String uid, String productId) async {
    try {
      final ref = _storage.ref().child('comercos/$uid/products/$productId/image.jpg');
      await ref.delete();
    } catch (e) {
      // Ignore error if image doesn't exist
      print('Error eliminant la imatge del producte: $e');
    }
  }
}
