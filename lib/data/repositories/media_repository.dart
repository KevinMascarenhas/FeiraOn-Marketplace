import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../utils/app_exception.dart';
import '../services/firestore_service.dart';

/// Fotos enviadas pelo app (produtos e perfil) — `media/{id}`.
///
/// O projeto está no plano gratuito (Spark), que não inclui o Cloud
/// Storage. Por isso a foto, já reduzida pelo app, é guardada em base64
/// num documento do Firestore (limite de 1 MB por documento). Os outros
/// documentos apontam para ela com o endereço `media:<id>`, que o
/// `NetImage` sabe abrir.
class MediaRepository {
  MediaRepository(this._firestore);

  final FirestoreService _firestore;

  /// Tamanho máximo da foto (bytes) — cabe com folga num documento.
  static const maxBytes = 700 * 1024;

  static const scheme = 'media:';

  static bool isMediaUrl(String? url) => url?.startsWith(scheme) ?? false;

  static String idOf(String url) => url.substring(scheme.length);

  /// Guarda a foto e devolve o endereço `media:<id>`.
  Future<String> upload({
    required String ownerId,
    required Uint8List bytes,
    String contentType = 'image/jpeg',
  }) async {
    if (bytes.length > maxBytes) {
      throw const AppException(
        'Foto muito grande. Escolha uma imagem menor (até 700 KB).',
      );
    }
    try {
      final ref = await _firestore.collection(FirestorePaths.media).add({
        'ownerId': ownerId,
        'contentType': contentType,
        'data': base64Encode(bytes),
        'createdAt': FieldValue.serverTimestamp(),
      });
      return '$scheme${ref.id}';
    } on FirebaseException {
      throw const AppException(
        'Não foi possível enviar a foto. Verifique sua conexão.',
      );
    }
  }

  /// Bytes da foto `media:<id>` (`null` se não existir).
  Future<Uint8List?> fetch(String url) async {
    final doc = await _firestore
        .collection(FirestorePaths.media)
        .doc(idOf(url))
        .get();
    final data = doc.data()?['data'] as String?;
    return data == null ? null : base64Decode(data);
  }
}
