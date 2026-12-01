import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_quill/flutter_quill.dart'
    show FlutterQuillLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notat/models/note.dart';
import 'package:notat/providers/auth_provider.dart';
import 'package:notat/providers/note_provider.dart';
import 'package:notat/widgets/notesRelated/note_cards.dart';

import '../resources/firestore_com_metadados.dart';

const _uid = 'usuario-de-teste';

void main() {
  late FirestoreComMetadados firestore;

  setUp(() {
    firestore = FirestoreComMetadados();
  });

  tearDown(() async {
    await firestore.fechar();
  });

  DocumentoComMetadados documentoDeNota({
    required String id,
    required String titulo,
    required bool hasPendingWrites,
    String pasta = 'All',
  }) {
    return DocumentoComMetadados(
      id: id,
      hasPendingWrites: hasPendingWrites,
      dados: {
        'uid': id,
        'title': titulo,
        'document': '[{"insert":"Conteudo de teste\\n"}]',
        'searchableDocument': 'conteudo de teste',
        'folderId': pasta,
        'date': Timestamp.fromDate(DateTime(2026, 12, 1)),
      },
    );
  }

  Future<void> abreLista(
    WidgetTester tester,
    StreamProvider<List<Note>> provider,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          firebaseFirestoreProvider.overrideWithValue(firestore),
          currentUidProvider.overrideWithValue(_uid),
        ],
        child: MaterialApp(
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            FlutterQuillLocalizations.delegate,
          ],
          home: Scaffold(
            body: Consumer(
              builder: (_, ref, _) => NoteCards(ref.watch(provider)),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets(
    'nota com escrita pendente mostra o icone de aguardando envio e ele some quando o servidor confirma',
    (tester) async {
      await abreLista(tester, notesProvider);

      firestore.emitir([
        documentoDeNota(
          id: 'nota-offline',
          titulo: 'Nota offline',
          hasPendingWrites: true,
        ),
      ]);
      await tester.pump();
      await tester.pump();

      expect(find.text('Nota offline'), findsOneWidget);
      expect(find.byIcon(Icons.cloud_upload_outlined), findsOneWidget);
      final icone = tester.widget<Icon>(
        find.byIcon(Icons.cloud_upload_outlined),
      );
      expect(icone.semanticLabel, 'Pending sync');

      // O servidor confirma a escrita: os dados nao mudam, so o metadado
      // hasPendingWrites muda de true para false.
      firestore.emitir([
        documentoDeNota(
          id: 'nota-offline',
          titulo: 'Nota offline',
          hasPendingWrites: false,
        ),
      ], apenasMetadados: true);
      await tester.pump();
      await tester.pump();

      expect(find.text('Nota offline'), findsOneWidget);
      expect(find.byIcon(Icons.cloud_upload_outlined), findsNothing);
    },
  );

  testWidgets(
    'nota ja confirmada pelo servidor chega sem o icone de aguardando envio',
    (tester) async {
      await abreLista(tester, notesProvider);

      firestore.emitir([
        documentoDeNota(
          id: 'nota-enviada',
          titulo: 'Nota enviada',
          hasPendingWrites: false,
        ),
      ]);
      await tester.pump();
      await tester.pump();

      expect(find.text('Nota enviada'), findsOneWidget);
      expect(find.byIcon(Icons.cloud_upload_outlined), findsNothing);
    },
  );

  testWidgets(
    'nota pendente dentro de uma pasta tambem mostra o icone ate o servidor confirmar',
    (tester) async {
      await abreLista(tester, notesInFolderProvider('Trabalho'));

      firestore.emitir([
        documentoDeNota(
          id: 'nota-pasta',
          titulo: 'Nota na pasta',
          pasta: 'Trabalho',
          hasPendingWrites: true,
        ),
      ]);
      await tester.pump();
      await tester.pump();

      expect(find.text('Nota na pasta'), findsOneWidget);
      expect(find.byIcon(Icons.cloud_upload_outlined), findsOneWidget);

      firestore.emitir([
        documentoDeNota(
          id: 'nota-pasta',
          titulo: 'Nota na pasta',
          pasta: 'Trabalho',
          hasPendingWrites: false,
        ),
      ], apenasMetadados: true);
      await tester.pump();
      await tester.pump();

      expect(find.text('Nota na pasta'), findsOneWidget);
      expect(find.byIcon(Icons.cloud_upload_outlined), findsNothing);
    },
  );
}
