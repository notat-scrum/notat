import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_quill/flutter_quill.dart'
    show FlutterQuillLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notat/models/note.dart';
import 'package:notat/providers/auth_provider.dart';
import 'package:notat/providers/folders_provider.dart';
import 'package:notat/resources/user_collections.dart';
import 'package:notat/screens/errorAndLoading/empty_result.dart';
import 'package:notat/screens/errorAndLoading/error_screen.dart';
import 'package:notat/screens/errorAndLoading/loading_screen.dart';
import 'package:notat/screens/functionalities/edit_note.dart';
import 'package:notat/widgets/notesRelated/note_cards.dart';

const _uid = 'usuario-de-teste';

void main() {
  late FakeFirebaseFirestore db;

  final nota = Note(
    uid: 'nota-1',
    title: 'Nota de teste',
    document: '[{"insert":"Texto\\n"}]',
    searchableDocument: 'texto',
    folderId: 'Trabalho',
    date: DateTime(2026, 12, 1),
  );

  setUp(() {
    db = FakeFirebaseFirestore();
  });

  Future<void> montaLista(
    WidgetTester tester,
    AsyncValue<List<Note>> snapshot,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          firebaseFirestoreProvider.overrideWithValue(db),
          currentUidProvider.overrideWithValue(_uid),
          folderProvider.overrideWithValue(
            const AsyncData(['All', 'Trabalho']),
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            FlutterQuillLocalizations.delegate,
          ],
          home: Scaffold(body: NoteCards(snapshot)),
        ),
      ),
    );
  }

  testWidgets('NoteCards mostra LoadingScreen enquanto carrega', (
    tester,
  ) async {
    await montaLista(tester, const AsyncLoading());

    expect(find.byType(LoadingScreen), findsOneWidget);
  });

  testWidgets('NoteCards mostra ErrorPage quando ha erro', (tester) async {
    await montaLista(tester, AsyncError(Exception('falha'), StackTrace.empty));

    expect(find.byType(ErrorPage), findsOneWidget);
  });

  testWidgets('NoteCards mostra EmptyResult quando a lista esta vazia', (
    tester,
  ) async {
    await montaLista(tester, const AsyncData([]));

    expect(find.byType(EmptyResult), findsOneWidget);
  });

  testWidgets('tocar no card abre a tela de edicao da nota', (tester) async {
    await db.notesOf(_uid).doc(nota.uid).set(nota.toFirestore());
    await montaLista(tester, AsyncData([nota]));

    expect(find.text('Nota de teste'), findsOneWidget);
    expect(find.text('Trabalho'), findsOneWidget);

    await tester.tap(find.text('Nota de teste'));
    await tester.pumpAndSettle();

    final edicao = tester.widget<EditNote>(find.byType(EditNote));
    expect(edicao.noteUid, nota.uid);
  });
}
