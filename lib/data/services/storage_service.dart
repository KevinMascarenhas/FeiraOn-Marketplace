import 'dart:typed_data';

import 'package:firebase_storage/firebase_storage.dart';

/// Upload de imagens (fotos de produtos, logo/banner de loja, avatar).
///
/// Estrutura no bucket:
///   stores/{storeId}/logo.jpg
///   stores/{storeId}/products/{productId}/{n}.jpg
///   users/{uid}/avatar.jpg
class StorageService {
  StorageService(this._storage);

  final FirebaseStorage _storage;

  Future<String> uploadImage({
    required String path,
    required Uint8List bytes,
    String contentType = 'image/jpeg',
  }) async {
    final ref = _storage.ref(path);
    await ref.putData(bytes, SettableMetadata(contentType: contentType));
    return ref.getDownloadURL();
  }

  Future<void> delete(String path) => _storage.ref(path).delete();
}
