import 'package:__NAME__/notes_api.dart';
import 'package:__NAME__/notes_page.dart';
import 'package:material_ui/material_ui.dart';

/// Override with `--dart-define=API_URL=http://host:port`.
const apiUrl = String.fromEnvironment(
  'API_URL',
  defaultValue: 'http://127.0.0.1:3000',
);

/// Starts the app. Only `script/e2e` runs it: unit tests build the app
/// themselves.
// coverage:ignore-start
void main() => runApp(NotesApp(api: NotesApi(Uri.parse(apiUrl))));
// coverage:ignore-end

/// The app: a single screen of notes.
class NotesApp extends StatelessWidget {
  /// Creates the app for the API behind [api].
  const new({required this.api, super.key});

  /// Where the notes come from.
  final NotesApi api;

  @override
  Widget build(BuildContext context) =>
      MaterialApp(title: '__NAME__', home: NotesPage(api: api));
}
