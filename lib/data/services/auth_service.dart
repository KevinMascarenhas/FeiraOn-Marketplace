import 'package:firebase_auth/firebase_auth.dart';

/// Acesso direto ao Firebase Authentication.
/// Só os repositórios usam esta classe — nunca as Views/ViewModels.
class AuthService {
  AuthService(this._auth);

  final FirebaseAuth _auth;

  Stream<User?> authStateChanges() => _auth.authStateChanges();

  /// Como [authStateChanges], mas também avisa quando o usuário é
  /// recarregado (ex.: depois de confirmar o e-mail).
  Stream<User?> userChanges() => _auth.userChanges();

  User? get currentUser => _auth.currentUser;

  Future<UserCredential> signIn({
    required String email,
    required String password,
  }) => _auth.signInWithEmailAndPassword(email: email, password: password);

  Future<UserCredential> signUp({
    required String email,
    required String password,
  }) => _auth.createUserWithEmailAndPassword(email: email, password: password);

  Future<void> sendPasswordReset(String email) async {
    await _auth.setLanguageCode('pt-BR');
    await _auth.sendPasswordResetEmail(email: email);
  }

  /// Envia o e-mail de confirmação do Firebase (em português).
  Future<void> sendEmailVerification() async {
    await _auth.setLanguageCode('pt-BR');
    await _auth.currentUser?.sendEmailVerification();
  }

  /// Recarrega o usuário e renova o token, para o app e as regras do
  /// Firestore enxergarem `emailVerified` atualizado.
  Future<bool> reloadUser() async {
    final user = _auth.currentUser;
    if (user == null) return false;
    await user.reload();
    final fresh = _auth.currentUser;
    if (fresh?.emailVerified ?? false) await fresh!.getIdToken(true);
    return fresh?.emailVerified ?? false;
  }

  Future<void> signOut() => _auth.signOut();
}
