import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:__NAME__/main.dart';
import 'package:__NAME__/notes_api.dart';

class FakeApi extends NotesApi {
  FakeApi() : super(Uri.parse('http://fake.invalid'));

  final notes = <String>[];
  bool down = false;

  @override
  Future<List<String>> list() async {
    if (down) throw const ApiException('Cannot reach the API');
    return List.of(notes);
  }

  @override
  Future<void> create(String title) async {
    if (down) throw const ApiException('Cannot reach the API');
    notes.add(title);
  }
}

void main() {
  testWidgets('adds a note and shows it', (tester) async {
    await tester.pumpWidget(NotesApp(api: FakeApi()));
    await tester.enterText(find.byType(TextField), 'First');
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(ListTile, 'First'), findsOneWidget);
  });

  testWidgets('shows an error, keeps the draft and recovers', (tester) async {
    final api = FakeApi()..down = true;
    await tester.pumpWidget(NotesApp(api: api));
    await tester.enterText(find.byType(TextField), 'Draft');
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    expect(find.text('Cannot reach the API'), findsOneWidget);
    expect(find.text('Draft'), findsOneWidget);

    api.down = false;
    await tester.tap(find.byTooltip('Reload'));
    await tester.pumpAndSettle();

    expect(find.text('Cannot reach the API'), findsNothing);
  });
}
