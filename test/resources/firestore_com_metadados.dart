import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

/// Firestore fake que permite emitir snapshots com metadados controlados
/// (como hasPendingWrites), respeitando includeMetadataChanges igual ao SDK.
class FirestoreComMetadados extends Fake implements FirebaseFirestore {
  final StreamController<_Emissao> _emissoes =
      StreamController<_Emissao>.broadcast();

  /// Valor de includeMetadataChanges usado na ultima assinatura de snapshots().
  bool? ultimoIncludeMetadataChanges;

  /// Emite uma lista de documentos para as consultas assinadas.
  ///
  /// Quando [apenasMetadados] e true, simula a confirmacao do servidor sem
  /// mudanca nos dados: so listeners com includeMetadataChanges: true recebem.
  void emitir(
    List<DocumentoComMetadados> docs, {
    bool apenasMetadados = false,
  }) {
    _emissoes.add(
      _Emissao(
        _QuerySnapshotComMetadados(docs),
        apenasMetadados: apenasMetadados,
      ),
    );
  }

  Future<void> fechar() => _emissoes.close();

  Stream<QuerySnapshot<Map<String, dynamic>>> _snapshots({
    required bool includeMetadataChanges,
  }) {
    ultimoIncludeMetadataChanges = includeMetadataChanges;
    return _emissoes.stream
        .where((emissao) => includeMetadataChanges || !emissao.apenasMetadados)
        .map((emissao) => emissao.snapshot);
  }

  @override
  CollectionReference<Map<String, dynamic>> collection(String collectionPath) =>
      _ColecaoComMetadados(this);
}

class _Emissao {
  _Emissao(this.snapshot, {required this.apenasMetadados});

  final QuerySnapshot<Map<String, dynamic>> snapshot;
  final bool apenasMetadados;
}

// ignore: subtype_of_sealed_class
class DocumentoComMetadados extends Fake
    implements QueryDocumentSnapshot<Map<String, dynamic>> {
  DocumentoComMetadados({
    required this.id,
    required this.dados,
    required bool hasPendingWrites,
    bool isFromCache = false,
  }) : metadata = _MetadadosSnapshot(
         hasPendingWrites: hasPendingWrites,
         isFromCache: isFromCache,
       );

  final Map<String, dynamic> dados;

  @override
  final String id;

  @override
  final SnapshotMetadata metadata;

  @override
  bool get exists => true;

  @override
  Map<String, dynamic> data() => Map<String, dynamic>.from(dados);
}

// ignore: subtype_of_sealed_class
class _MetadadosSnapshot extends Fake implements SnapshotMetadata {
  _MetadadosSnapshot({
    required this.hasPendingWrites,
    required this.isFromCache,
  });

  @override
  final bool hasPendingWrites;

  @override
  final bool isFromCache;
}

// ignore: subtype_of_sealed_class
class _QuerySnapshotComMetadados extends Fake
    implements QuerySnapshot<Map<String, dynamic>> {
  _QuerySnapshotComMetadados(this.docs);

  @override
  final List<QueryDocumentSnapshot<Map<String, dynamic>>> docs;
}

// ignore: subtype_of_sealed_class
class _QueryComMetadados extends Fake implements Query<Map<String, dynamic>> {
  _QueryComMetadados(this._firestore);

  final FirestoreComMetadados _firestore;

  @override
  Query<Map<String, dynamic>> orderBy(
    Object field, {
    bool descending = false,
  }) => this;

  @override
  Query<Map<String, dynamic>> where(
    Object field, {
    Object? isEqualTo,
    Object? isNotEqualTo,
    Object? isLessThan,
    Object? isLessThanOrEqualTo,
    Object? isGreaterThan,
    Object? isGreaterThanOrEqualTo,
    Object? arrayContains,
    Iterable<Object?>? arrayContainsAny,
    Iterable<Object?>? whereIn,
    Iterable<Object?>? whereNotIn,
    bool? isNull,
  }) => this;

  @override
  Stream<QuerySnapshot<Map<String, dynamic>>> snapshots({
    bool includeMetadataChanges = false,
    ListenSource source = ListenSource.defaultSource,
  }) => _firestore._snapshots(includeMetadataChanges: includeMetadataChanges);
}

// ignore: subtype_of_sealed_class
class _ColecaoComMetadados extends _QueryComMetadados
    implements CollectionReference<Map<String, dynamic>> {
  _ColecaoComMetadados(super.firestore);

  @override
  DocumentReference<Map<String, dynamic>> doc([String? path]) =>
      _DocumentoRefComMetadados(_firestore);
}

// ignore: subtype_of_sealed_class
class _DocumentoRefComMetadados extends Fake
    implements DocumentReference<Map<String, dynamic>> {
  _DocumentoRefComMetadados(this._firestore);

  final FirestoreComMetadados _firestore;

  @override
  CollectionReference<Map<String, dynamic>> collection(String collectionPath) =>
      _ColecaoComMetadados(_firestore);
}
