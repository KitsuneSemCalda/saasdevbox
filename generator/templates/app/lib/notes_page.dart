import 'dart:async';

import 'package:__NAME__/notes_api.dart';
import 'package:material_ui/material_ui.dart';

/// The notes screen: a field to add a note and the list of notes.
class NotesPage extends StatefulWidget {
  /// Creates the screen for the API behind [api].
  const new({required this.api, super.key});

  /// Where the notes come from.
  final NotesApi api;

  @override
  State<NotesPage> createState() => _NotesPageState();
}

class _NotesPageState extends State<NotesPage> {
  final _title = TextEditingController();
  List<String> _notes = const [];
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    unawaited(_run(() async {}));
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  /// Runs [action], then reloads the list, showing any API error.
  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
      final notes = await widget.api.list();
      if (mounted) setState(() => _notes = notes);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _add() => unawaited(
    _run(() async {
      final text = _title.text;
      await widget.api.create(text);
      // Keep what was typed while the request was pending, and do not touch
      // a controller that was disposed in the meantime.
      if (mounted && _title.text == text) _title.clear();
    }),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notes'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Reload',
            onPressed: _busy ? null : () => unawaited(_run(() async {})),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _title,
                    decoration: const InputDecoration(labelText: 'New note'),
                    onSubmitted: (_) => _add(),
                  ),
                ),
                TextButton(
                  onPressed: _busy ? null : _add,
                  child: const Text('Add'),
                ),
              ],
            ),
            if (_busy) const LinearProgressIndicator(),
            if (_error != null)
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            Expanded(
              child: ListView(
                children: [
                  for (final note in _notes) ListTile(title: Text(note)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
