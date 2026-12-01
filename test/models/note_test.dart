import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notat/models/note.dart';

import '../resources/firestore_com_metadados.dart';

void main() {
  final dataBase = DateTime(2026, 12, 1, 10, 30);

  group('Note.fromFirestore', () {
    test('le hasPendingWrites dos metadados do snapshot', () {
      final pendente = DocumentoComMetadados(
        id: 'nota-1',
        hasPendingWrites: true,
        dados: {
          'uid': 'nota-1',
          'title': 'Sem internet',
          'document': '[{"insert":"Texto\\n"}]',
          'searchableDocument': 'texto',
          'folderId': 'Trabalho',
          'date': Timestamp.fromDate(dataBase),
        },
      );
      final confirmada = DocumentoComMetadados(
        id: 'nota-1',
        hasPendingWrites: false,
        dados: pendente.dados,
      );

      final notaPendente = Note.fromFirestore(pendente);
      final notaConfirmada = Note.fromFirestore(confirmada);

      expect(notaPendente.hasPendingWrites, isTrue);
      expect(notaConfirmada.hasPendingWrites, isFalse);
      expect(notaPendente.title, 'Sem internet');
      expect(notaPendente.folderId, 'Trabalho');
      expect(notaPendente.date, dataBase);
    });

    test('preenche valores padrao quando campos opcionais faltam', () {
      final incompleto = DocumentoComMetadados(
        id: 'doc-sem-campos',
        hasPendingWrites: false,
        dados: const {},
      );

      final nota = Note.fromFirestore(incompleto);

      expect(nota.uid, 'doc-sem-campos');
      expect(nota.title, Note.tituloPadrao);
      expect(nota.document, '');
      expect(nota.searchableDocument, '');
      expect(nota.folderId, 'All');
      expect(nota.hasPendingWrites, isFalse);
    });
  });

  group('Note.toFirestore', () {
    test('nao grava hasPendingWrites no documento do Firestore', () {
      final nota = Note(
        uid: 'nota-1',
        title: 'Offline',
        document: '[{"insert":"Texto\\n"}]',
        searchableDocument: 'texto',
        folderId: 'All',
        date: dataBase,
        hasPendingWrites: true,
      );

      final mapa = nota.toFirestore();

      expect(mapa.containsKey('hasPendingWrites'), isFalse);
      expect(
        mapa.keys,
        unorderedEquals([
          'uid',
          'title',
          'document',
          'searchableDocument',
          'folderId',
          'date',
        ]),
      );
      expect(mapa['uid'], 'nota-1');
      expect(mapa['title'], 'Offline');
      expect(mapa['date'], Timestamp.fromDate(dataBase));
    });
  });

  group('Note.fromEditor', () {
    test('normaliza titulo vazio, texto buscavel e nasce sem pendencia', () {
      final nota = Note.fromEditor(
        uid: 'nota-2',
        title: '',
        document: '[{"insert":"Linha 1\\nLinha 2\\n"}]',
        plainText: 'Linha 1\nLinha 2\n',
        folderId: 'All',
        date: dataBase,
      );

      expect(nota.title, Note.tituloPadrao);
      expect(nota.searchableDocument, 'linha 1 linha 2');
      expect(nota.hasPendingWrites, isFalse);
    });
  });
}
