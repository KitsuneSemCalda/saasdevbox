import 'dart:async';

import 'package:__NAME__/main.dart';
import 'package:__NAME__/notes_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockNotesApi extends Mock implements NotesApi;

void main() {
  late _MockNotesApi api;
  late List<String> notes;
  late bool down;

  setUp(() {
    api = _MockNotesApi();
    notes = [];
    down = false;
    when(() => api.list()).thenAnswer((_) async {
      if (down) throw const ApiException('Cannot reach the API');
      return List.of(notes);
    });
    when(() => api.create(any())).thenAnswer((call) async {
      if (down) throw const ApiException('Cannot reach the API');
      notes.add(call.positionalArguments.first as String);
    });
  });

  testWidgets('adds a note and shows it', (tester) async {
    await tester.pumpWidget(NotesApp(api: api));
    await tester.enterText(find.byType(TextField), 'First');
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(ListTile, 'First'), findsOneWidget);
    verify(() => api.create('First')).called(1);
  });

  testWidgets('adds the note when the keyboard submits it', (tester) async {
    await tester.pumpWidget(NotesApp(api: api));
    await tester.enterText(find.byType(TextField), 'Typed');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    verify(() => api.create('Typed')).called(1);
  });

  testWidgets('keeps text typed while a note is being created', (tester) async {
    final pending = Completer<void>();
    when(() => api.create(any())).thenAnswer((_) => pending.future);
    await tester.pumpWidget(NotesApp(api: api));
    await tester.enterText(find.byType(TextField), 'First');
    await tester.tap(find.text('Add'));
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'Second');
    pending.complete();
    await tester.pumpAndSettle();

    expect(find.text('Second'), findsOneWidget);
  });

  testWidgets('clears the field when nothing was typed meanwhile', (tester) async {
    await tester.pumpWidget(NotesApp(api: api));
    await tester.enterText(find.byType(TextField), 'First');
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, isEmpty);
  });

  testWidgets('survives the screen being removed while a note is created', (tester) async {
    final pending = Completer<void>();
    when(() => api.create(any())).thenAnswer((_) => pending.future);
    await tester.pumpWidget(NotesApp(api: api));
    await tester.enterText(find.byType(TextField), 'First');
    await tester.tap(find.text('Add'));
    await tester.pump();
    await tester.pumpWidget(const SizedBox());
    pending.complete();
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('shows an error, keeps the draft and recovers', (tester) async {
    down = true;
    await tester.pumpWidget(NotesApp(api: api));
    await tester.enterText(find.byType(TextField), 'Draft');
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    expect(find.text('Cannot reach the API'), findsWidgets);
    expect(find.text('Draft'), findsOneWidget);

    down = false;
    await tester.tap(find.byTooltip('Reload'));
    await tester.pumpAndSettle();

    expect(find.text('Cannot reach the API'), findsNothing);
  });

  testWidgets('meets the accessibility guidelines', (tester) async {
    final semantics = tester.ensureSemantics();
    notes.add('First');
    await tester.pumpWidget(NotesApp(api: api));
    await tester.pumpAndSettle();

    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    semantics.dispose();
  });
}
