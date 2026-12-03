import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/models/app_config.dart';
import '../domain/models/app_user.dart';
import '../domain/models/coordinates.dart';
import '../domain/models/listings.dart';
import 'catalog/catalog_loader.dart';
import 'repositories/address_repository.dart';
import 'repositories/auth_repository.dart';
import 'repositories/catalog_repository.dart';
import 'repositories/category_repository.dart';
import 'repositories/chat_repository.dart';
import 'repositories/config_repository.dart';
import 'repositories/favorites_repository.dart';
import 'repositories/media_repository.dart';
import 'repositories/notification_repository.dart';
import 'repositories/offer_repository.dart';
import 'repositories/order_repository.dart';
import 'repositories/product_repository.dart';
import 'repositories/review_repository.dart';
import 'repositories/seed_repository.dart';
import 'repositories/store_repository.dart';
import 'repositories/user_repository.dart';
import 'services/auth_service.dart';
import 'services/firestore_service.dart';
import 'services/location_service.dart';

// =============================================================
// Injeção de dependências com Riverpod.
// Em testes, sobrescreva qualquer provider com `overrideWithValue`.
// =============================================================

// --- SDKs do Firebase ---
final firebaseAuthProvider = Provider<FirebaseAuth>(
  (ref) => FirebaseAuth.instance,
);
final firebaseFirestoreProvider = Provider<FirebaseFirestore>(
  (ref) => FirebaseFirestore.instance,
);

// --- Services ---
final authServiceProvider = Provider<AuthService>(
  (ref) => AuthService(ref.watch(firebaseAuthProvider)),
);
final firestoreServiceProvider = Provider<FirestoreService>(
  (ref) => FirestoreService(ref.watch(firebaseFirestoreProvider)),
);
final locationServiceProvider = Provider<LocationService>(
  (ref) => const LocationService(),
);

/// Última posição conhecida do usuário (`null` = sem localização).
/// Quem preenche é o `UserLocationViewModel`.
class UserPositionNotifier extends Notifier<Coordinates?> {
  @override
  Coordinates? build() => null;

  void set(Coordinates? position) => state = position;
}

final userPositionProvider =
    NotifierProvider<UserPositionNotifier, Coordinates?>(
      UserPositionNotifier.new,
    );

// --- Repositórios ---
final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(
    ref.watch(authServiceProvider),
    ref.watch(firestoreServiceProvider),
  ),
);
final categoryRepositoryProvider = Provider<CategoryRepository>(
  (ref) => CategoryRepository(ref.watch(firestoreServiceProvider)),
);
final storeRepositoryProvider = Provider<StoreRepository>(
  (ref) => StoreRepository(ref.watch(firestoreServiceProvider)),
);
final productRepositoryProvider = Provider<ProductRepository>(
  (ref) => ProductRepository(ref.watch(firestoreServiceProvider)),
);
final offerRepositoryProvider = Provider<OfferRepository>(
  (ref) => OfferRepository(ref.watch(firestoreServiceProvider)),
);
final favoritesRepositoryProvider = Provider<FavoritesRepository>(
  (ref) => FavoritesRepository(ref.watch(firestoreServiceProvider)),
);
final addressRepositoryProvider = Provider<AddressRepository>(
  (ref) => AddressRepository(ref.watch(firestoreServiceProvider)),
);
final userRepositoryProvider = Provider<UserRepository>(
  (ref) => UserRepository(ref.watch(firestoreServiceProvider)),
);
final configRepositoryProvider = Provider<ConfigRepository>(
  (ref) => ConfigRepository(ref.watch(firestoreServiceProvider)),
);
final reviewRepositoryProvider = Provider<ReviewRepository>(
  (ref) => ReviewRepository(ref.watch(firestoreServiceProvider)),
);
final seedRepositoryProvider = Provider<SeedRepository>(
  (ref) => SeedRepository(ref.watch(firestoreServiceProvider)),
);
final mediaRepositoryProvider = Provider<MediaRepository>(
  (ref) => MediaRepository(ref.watch(firestoreServiceProvider)),
);
final orderRepositoryProvider = Provider<OrderRepository>(
  (ref) => OrderRepository(ref.watch(firestoreServiceProvider)),
);
final notificationRepositoryProvider = Provider<NotificationRepository>(
  (ref) => NotificationRepository(ref.watch(firestoreServiceProvider)),
);
final chatRepositoryProvider = Provider<ChatRepository>(
  (ref) => ChatRepository(ref.watch(firestoreServiceProvider)),
);

/// Catálogo lido do Firestore, atualizado em tempo real.
final catalogSnapshotProvider = StreamProvider<CatalogRepository>(
  (ref) => CatalogLoader(ref.watch(firestoreServiceProvider)).watch(),
);

/// Vitrine das telas: sempre o que está no Firestore.
///
/// Enquanto a primeira leitura não chega (ou sem conexão), o catálogo fica
/// vazio e as telas mostram os estados vazios. Para popular o banco, veja
/// `tools/seed/README.md`.
///
/// Com a localização do usuário, cada loja ganha a distância até ele.
final catalogRepositoryProvider = Provider<CatalogRepository>((ref) {
  final catalog =
      ref.watch(catalogSnapshotProvider).value ?? CatalogRepository.empty();
  final position = ref.watch(userPositionProvider);
  return position == null ? catalog : catalog.withDistancesFrom(position);
});

/// `true` enquanto o catálogo ainda não foi lido pela primeira vez.
final catalogLoadingProvider = Provider<bool>(
  (ref) => ref.watch(catalogSnapshotProvider).value == null,
);

/// Conteúdo editável da Home e de Categorias (`app_config/home`).
final homeConfigProvider = StreamProvider<HomeConfig>(
  (ref) => ref.watch(configRepositoryProvider).watchHome(),
);

/// Loja pelo id, para cards que mostram bairro e distância.
final catalogStoreProvider = Provider.family<StoreListing?, String>(
  (ref, storeId) => ref.watch(catalogRepositoryProvider).storeById(storeId),
);

// --- Sessão (estado global) ---

/// Usuário do Firebase Auth; `null` = visitante (login não é obrigatório).
final authStateProvider = StreamProvider<User?>(
  (ref) => ref.watch(authRepositoryProvider).authStateChanges(),
);

/// Perfil completo (`users/{uid}`) do usuário logado.
final currentUserProvider = StreamProvider<AppUser?>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return Stream.value(null);
  return ref.watch(authRepositoryProvider).watchUser(user.uid);
});

/// Foto do usuário logado (`null` para visitantes ou sem foto).
final currentUserPhotoProvider = Provider<String?>(
  (ref) => ref.watch(currentUserProvider).value?.photoUrl,
);

/// `true` quando o usuário logado já confirmou o e-mail.
final emailVerifiedProvider = Provider<bool>(
  (ref) => ref.watch(authStateProvider).value?.emailVerified ?? false,
);
