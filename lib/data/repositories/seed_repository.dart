import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../utils/app_exception.dart';
import '../services/firestore_service.dart';

/// Importa no Firestore o seed de `assets/seed/seed_data.json` (dados de
/// demonstração). Só funciona para `role: admin` (ver `firestore.rules`).
///
/// O arquivo é um mapa `caminho/do/documento -> campos`. Datas usam os
/// marcadores `"__now__"`, `"__now-1d__"` e `"__now+60d__"`.
///
/// O seed não traz avaliações (lojas e produtos começam com nota zerada).
/// Antes de gravar, apaga as avaliações que já existiam nas lojas e nos
/// produtos do seed, para a nota bater com a lista de avaliações. Lojas que
/// já existem mantêm o `ownerId` atual (o dono não volta a ser "demo").
class SeedRepository {
  SeedRepository(this._firestore);

  final FirestoreService _firestore;

  static final _marker = RegExp(r'^__now(?:([+-])(\d+)d)?__$');

  /// Grava os documentos e devolve quantos foram gravados.
  Future<int> importJson(String json, {DateTime? now}) async {
    final docs = (jsonDecode(json) as Map).cast<String, dynamic>();
    final at = now ?? DateTime.now();
    final writes = [
      for (final entry in docs.entries)
        (
          _firestore.db.doc(entry.key),
          convert(entry.value, at) as Map<String, dynamic>,
        ),
    ];
    try {
      await _clearReviews(docs.keys);
      await _keepStoreOwners(writes);
      for (var start = 0; start < writes.length; start += 400) {
        final batch = _firestore.db.batch();
        for (final (ref, data) in writes.skip(start).take(400)) {
          batch.set(ref, data);
        }
        await batch.commit();
      }
      return writes.length;
    } on FirebaseException catch (e) {
      throw AppException(
        e.code == 'permission-denied'
            ? 'Só administradores podem importar os dados. Confira o seu '
                  '"role" em users/ no console do Firebase.'
            : 'Não foi possível gravar os dados de demonstração '
                  '(${e.code}: ${e.message ?? 'sem detalhes'}).',
      );
    }
  }

  /// Lojas que já existem continuam com o dono atual: sem isso, importar de
  /// novo voltava o `ownerId` para "demo" e o lojista perdia a permissão de
  /// mudar o status dos pedidos (PERMISSION_DENIED).
  Future<void> _keepStoreOwners(
    List<(DocumentReference<Map<String, dynamic>>, Map<String, dynamic>)>
    writes,
  ) async {
    for (final (ref, data) in writes) {
      if (ref.parent.id != FirestorePaths.stores) continue;
      final current = await ref.get();
      keepOwner(data, current.data()?['ownerId']);
    }
  }

  /// Troca o `ownerId` do seed pelo dono atual da loja, se ela já tiver um.
  static void keepOwner(Map<String, dynamic> seed, Object? currentOwner) {
    if (currentOwner is String && currentOwner.isNotEmpty) {
      seed['ownerId'] = currentOwner;
    }
  }

  /// Apaga `stores/{id}/reviews` e `products/{id}/reviews` dos documentos
  /// do seed.
  Future<void> _clearReviews(Iterable<String> paths) async {
    final refs = <DocumentReference<Map<String, dynamic>>>[];
    for (final path in paths) {
      final parts = path.split('/');
      if (parts.length != 2) continue;
      final reviewsPath = switch (parts.first) {
        FirestorePaths.stores => FirestorePaths.reviews(parts.last),
        FirestorePaths.products => FirestorePaths.productReviews(parts.last),
        _ => null,
      };
      if (reviewsPath == null) continue;
      final snapshot = await _firestore.collection(reviewsPath).get();
      refs.addAll(snapshot.docs.map((d) => d.reference));
    }
    for (var start = 0; start < refs.length; start += 400) {
      final batch = _firestore.db.batch();
      for (final ref in refs.skip(start).take(400)) {
        batch.delete(ref);
      }
      await batch.commit();
    }
  }

  /// Converte os marcadores de data e copia mapas/listas.
  static Object? convert(Object? value, DateTime now) {
    if (value is String) {
      final m = _marker.firstMatch(value);
      if (m == null) return value;
      if (m.group(1) == null) return now;
      final days = int.parse(m.group(2)!);
      return now.add(Duration(days: m.group(1) == '+' ? days : -days));
    }
    if (value is Map) {
      return {
        for (final e in value.entries) e.key as String: convert(e.value, now),
      };
    }
    if (value is List) return [for (final v in value) convert(v, now)];
    return value;
  }
}
