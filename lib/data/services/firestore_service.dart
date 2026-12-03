import 'package:cloud_firestore/cloud_firestore.dart';

/// Nomes das coleções do Firestore (fonte única — ver docs/entidades-e-dados.md).
abstract final class FirestorePaths {
  static const users = 'users';
  static const stores = 'stores';
  static const products = 'products';
  static const categories = 'categories';
  static const orders = 'orders';
  static const offers = 'offers';
  static const hubs = 'hubs';
  static const appConfig = 'app_config';
  static const media = 'media';
  static const chats = 'chats';

  static String addresses(String uid) => '$users/$uid/addresses';
  static String favorites(String uid) => '$users/$uid/favorites';
  static String notifications(String uid) => '$users/$uid/notifications';
  static String reviews(String storeId) => '$stores/$storeId/reviews';

  /// Dados privados da loja (documento `legal`: CNPJ ou CPF).
  static String storePrivate(String storeId) => '$stores/$storeId/private';
  static const storeLegalDoc = 'legal';
  static String productReviews(String productId) =>
      '$products/$productId/reviews';

  /// Mensagens de uma conversa cliente-loja.
  static String chatMessages(String chatId) => '$chats/$chatId/messages';
}

/// Acesso ao Cloud Firestore + conversão de tipos do Firebase.
///
/// Os models do domínio não conhecem o Firebase: aqui convertemos
/// `Timestamp` em `DateTime` antes de chamar `Model.fromMap`. Na escrita,
/// o Firestore já aceita `DateTime` e grava como `Timestamp`.
class FirestoreService {
  FirestoreService(this.db);

  final FirebaseFirestore db;

  CollectionReference<Map<String, dynamic>> collection(String path) =>
      db.collection(path);

  /// Converte um documento em model.
  T fromDoc<T>(
    DocumentSnapshot<Map<String, dynamic>> doc,
    T Function(String id, Map<String, dynamic> data) builder,
  ) => builder(doc.id, normalize(doc.data() ?? const {}));

  /// Converte o resultado de uma query em lista de models.
  List<T> fromQuery<T>(
    QuerySnapshot<Map<String, dynamic>> snapshot,
    T Function(String id, Map<String, dynamic> data) builder,
  ) => snapshot.docs.map((doc) => fromDoc(doc, builder)).toList();

  static Map<String, dynamic> normalize(Map<String, dynamic> data) =>
      data.map((key, value) => MapEntry(key, _convert(value)));

  static Object? _convert(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is Map) {
      return normalize(Map<String, dynamic>.from(value));
    }
    if (value is List) return value.map(_convert).toList();
    return value;
  }
}
