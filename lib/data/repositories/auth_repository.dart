import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../domain/models/app_user.dart';
import '../../utils/app_exception.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';

/// Autenticação + perfil do usuário (`users/{uid}`).
class AuthRepository {
  AuthRepository(this._authService, this._firestore);

  final AuthService _authService;
  final FirestoreService _firestore;

  Stream<User?> authStateChanges() => _authService.authStateChanges();

  String? get currentUserId => _authService.currentUser?.uid;

  Stream<AppUser?> watchUser(String uid) => _firestore
      .collection(FirestorePaths.users)
      .doc(uid)
      .snapshots()
      .map((doc) => doc.exists ? _firestore.fromDoc(doc, AppUser.fromMap) : null);

  Future<void> signIn({required String email, required String password}) =>
      _guard(() => _authService.signIn(email: email.trim(), password: password));

  /// Cria a conta no Auth e o documento de perfil no Firestore.
  Future<void> signUp({
    required String name,
    required String email,
    required String password,
    String? phone,
  }) =>
      _guard(() async {
        final credential = await _authService.signUp(
          email: email.trim(),
          password: password,
        );
        final user = credential.user!;
        await user.updateDisplayName(name);

        final profile = AppUser(
          id: user.uid,
          name: name.trim(),
          email: email.trim(),
          phone: phone,
        );
        await _firestore.collection(FirestorePaths.users).doc(user.uid).set({
          ...profile.toMap(),
          'createdAt': FieldValue.serverTimestamp(),
        });
      });

  Future<void> sendPasswordReset(String email) =>
      _guard(() => _authService.sendPasswordReset(email.trim()));

  Future<void> signOut() => _authService.signOut();

  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } on FirebaseAuthException catch (e) {
      throw AppException(_messageFor(e.code));
    } on FirebaseException {
      throw const AppException('Não foi possível salvar seus dados. Tente novamente.');
    }
  }

  static String _messageFor(String code) => switch (code) {
        'invalid-email' => 'E-mail inválido.',
        'user-not-found' ||
        'wrong-password' ||
        'invalid-credential' =>
          'E-mail ou senha incorretos.',
        'email-already-in-use' => 'Este e-mail já está cadastrado.',
        'weak-password' => 'A senha precisa ter pelo menos 6 caracteres.',
        'too-many-requests' => 'Muitas tentativas. Aguarde um pouco.',
        'network-request-failed' => 'Sem conexão. Verifique sua internet.',
        _ => 'Não foi possível entrar. Tente novamente.',
      };
}
