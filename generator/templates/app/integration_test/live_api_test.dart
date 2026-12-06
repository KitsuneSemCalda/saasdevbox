// Talks to a real API. Run it through script/e2e, which controls the server.
import 'package:__NAME__/main.dart';
import 'package:__NAME__/notes_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

const phase = String.fromEnvironment('E2E_PHASE', defaultValue: 'create');
const title = 'Note written by the integration test';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> waitFor(WidgetTester tester, Finder finder) async {
    for (var i = 0; i < 100 && finder.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(finder, findsOneWidget);
  }

  testWidgets('live API: $phase', (tester) async {
    await tester.pumpWidget(NotesApp(api: NotesApi(Uri.parse(apiUrl))));
    await tester.pumpAndSettle();
    final note = find.widgetWithText(ListTile, title);

    if (phase == 'create') {
      await tester.enterText(find.byType(TextField), title);
      await tester.tap(find.text('Add'));
      await waitFor(tester, note);
    } else if (phase == 'read') {
      await waitFor(tester, note);
    } else {
      await waitFor(tester, find.textContaining('Cannot reach the API'));
    }
  });
}
