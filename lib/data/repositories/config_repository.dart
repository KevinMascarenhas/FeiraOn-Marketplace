import '../../domain/models/app_config.dart';
import '../services/firestore_service.dart';

/// Conteúdo editável do app (`app_config/{id}`), mantido pelo admin.
class ConfigRepository {
  ConfigRepository(this._firestore);

  final FirestoreService _firestore;

  /// Banner da Home, capa de Categorias e contato do suporte.
  /// Documento ausente = conteúdo vazio (as telas escondem os blocos).
  Stream<HomeConfig> watchHome() => _firestore
      .collection(FirestorePaths.appConfig)
      .doc('home')
      .snapshots()
      .map(
        (doc) => HomeConfig.fromMap(
          FirestoreService.normalize(doc.data() ?? const {}),
        ),
      );
}
