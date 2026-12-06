import 'package:material_ui/material_ui.dart';

import 'notes_api.dart';

class NotesPage extends StatefulWidget {
  const NotesPage({super.key, required this.api});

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
    _run(() async {});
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

  void _add() => _run(() async {
        await widget.api.create(_title.text);
        _title.clear();
      });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notes'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Reload',
            onPressed: _busy ? null : () => _run(() async {}),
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
