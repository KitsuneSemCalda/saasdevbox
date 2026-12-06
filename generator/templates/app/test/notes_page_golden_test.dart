import 'package:__NAME__/notes_api.dart';
import 'package:__NAME__/notes_page.dart';
import 'package:alchemist/alchemist.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockNotesApi extends Mock implements NotesApi;

/// Screenshots of the screen. A change to how it looks fails until someone
/// looks at the new image and accepts it: `flutter test --update-goldens`.
Future<void> main() async {
  Widget page({List<String> notes = const [], String? error}) {
    final api = _MockNotesApi();
    when(() => api.list()).thenAnswer((_) async {
      if (error != null) throw ApiException(error);
      return notes;
    });
    return SizedBox(width: 360, height: 360, child: NotesPage(api: api));
  }

  await goldenTest(
    'the notes screen',
    fileName: 'notes_page',
    pumpBeforeTest: onlyPumpAndSettle,
    builder: () => GoldenTestGroup(
      columns: 3,
      children: [
        GoldenTestScenario(name: 'empty', child: page()),
        GoldenTestScenario(
          name: 'with notes',
          child: page(notes: ['First', 'Second']),
        ),
        GoldenTestScenario(
          name: 'API unreachable',
          child: page(error: 'Cannot reach the API'),
        ),
      ],
    ),
  );
}
