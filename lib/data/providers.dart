import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/models/app_user.dart';
import '../domain/models/listings.dart';
import 'repositories/auth_repository.dart';
import 'repositories/catalog_repository.dart';
import 'repositories/category_repository.dart';
import 'repositories/order_repository.dart';
import 'repositories/product_repository.dart';
import 'repositories/store_repository.dart';
import 'services/auth_service.dart';
import 'services/firestore_service.dart';
import 'services/storage_service.dart';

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
final firebaseStorageProvider = Provider<FirebaseStorage>(
  (ref) => FirebaseStorage.instance,
);

// --- Services ---
final authServiceProvider = Provider<AuthService>(
  (ref) => AuthService(ref.watch(firebaseAuthProvider)),
);
final firestoreServiceProvider = Provider<FirestoreService>(
  (ref) => FirestoreService(ref.watch(firebaseFirestoreProvider)),
);
final storageServiceProvider = Provider<StorageService>(
  (ref) => StorageService(ref.watch(firebaseStorageProvider)),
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
final orderRepositoryProvider = Provider<OrderRepository>(
  (ref) => OrderRepository(ref.watch(firestoreServiceProvider)),
);

/// Vitrine das telas (dados de demonstração do protótipo por enquanto).
final catalogRepositoryProvider = Provider<CatalogRepository>(
  (ref) => const CatalogRepository(),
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
