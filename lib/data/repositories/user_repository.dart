import 'package:cloud_firestore/cloud_firestore.dart';

import '../../utils/app_exception.dart';
import '../services/firestore_service.dart';

/// Edição do perfil (`users/{uid}`). Login e cadastro ficam no
/// `AuthRepository`; o papel (`role`) só muda pelo cadastro de loja.
class UserRepository {
  UserRepository(this._firestore);

  final FirestoreService _firestore;

  Future<void> updateProfile(
    String uid, {
    required String name,
    String? phone,
    String? photoUrl,
  }) => _guard(
    () => _firestore.collection(FirestorePaths.users).doc(uid).update({
      'name': name.trim(),
      'phone': (phone == null || phone.trim().isEmpty) ? null : phone.trim(),
      'photoUrl': ?photoUrl,
    }),
  );

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on FirebaseException {
      throw const AppException(
        'Não foi possível salvar seu perfil. Verifique sua conexão.',
      );
    }
  }
}
