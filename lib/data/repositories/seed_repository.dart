import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../utils/app_exception.dart';
import '../services/firestore_service.dart';

/// Importa no Firestore o seed de `assets/seed/seed_data.json` (dados de
/// demonstração). Só funciona para `role: admin` (ver `firestore.rules`).
///
/// O arquivo é um mapa `caminho/do/documento -> campos`. Datas usam os
/// marcadores `"__now__"`, `"__now-1d__"` e `"__now+60d__"`.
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
            : 'Não foi possível gravar os dados de demonstração.',
      );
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
