import 'package:material_ui/material_ui.dart';

import 'notes_api.dart';
import 'notes_page.dart';

/// Override with `--dart-define=API_URL=http://host:port`.
const apiUrl = String.fromEnvironment(
  'API_URL',
  defaultValue: 'http://127.0.0.1:3000',
);

void main() => runApp(NotesApp(api: NotesApi(Uri.parse(apiUrl))));

class NotesApp extends StatelessWidget {
  const NotesApp({super.key, required this.api});

  final NotesApi api;

  @override
  Widget build(BuildContext context) =>
      MaterialApp(title: '__NAME__', home: NotesPage(api: api));
}
