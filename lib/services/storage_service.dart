import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;


class StorageService {
  static const String _cloudName = 'dfo6xgkw3';
  static const String _uploadPreset = 'somlocal';

  Future<String> _uploadToCloudinary(File file) async {
    if (!await file.exists()) {
      throw Exception('El fitxer no existeix');
    }

    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/$_cloudName/image/upload',
    );

    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = _uploadPreset
      ..files.add(await http.MultipartFile.fromPath(
        'file',
        file.path,
      ));

    final response = await request.send();
    final responseData = await response.stream.bytesToString();
    final decoded = jsonDecode(responseData);

    if (response.statusCode != 200) {
      throw Exception('Error pujant imatge a Cloudinary');
    }

    return decoded['secure_url'];
  }

  /// Returns the download URL of the uploaded image
  Future<String> uploadComercLogo(File file, String uid) async {
     return _uploadToCloudinary(file);
  }

  /// Deletes a commerce logo from Firebase Storage
  Future<void> deleteComercLogo(String uid) async {
  }

  /// Uploads a client profile photo to Firebase Storage
  /// Returns the download URL of the uploaded image
  Future<String> uploadClientFoto(File file, String uid) async {
    return _uploadToCloudinary(file);
  }

  /// Deletes a client profile photo from Firebase Storage
  Future<void> deleteClientFoto(String uid) async {
  }

  /// Uploads an association logo to Firebase Storage
  /// Returns the download URL of the uploaded image
  Future<String> uploadAssociacioLogo(File file, String uid) async {
    return _uploadToCloudinary(file);
  }

  /// Deletes an association logo from Firebase Storage
  Future<void> deleteAssociacioLogo(String uid) async {
  }

  /// Uploads a product image to Firebase Storage
  /// Returns the download URL of the uploaded image
  Future<String> uploadProductImage(File file, String uid, String productId) async {
     return _uploadToCloudinary(file);
  }

  /// Deletes a product image from Firebase Storage
  Future<void> deleteProductImage(String uid, String productId) async {
  }

  /// Uploads a campaign banner to Cloudinary
  /// Returns the download URL of the uploaded image
  Future<String> uploadCampaignBanner(File file, String associacioId) async {
    return _uploadToCloudinary(file);
  }
}
