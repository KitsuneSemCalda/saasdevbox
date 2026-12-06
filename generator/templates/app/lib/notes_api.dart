import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// An error with a message that is fit to show to the user.
class ApiException implements Exception {
  /// Creates an exception that shows [message].
  const new(this.message);

  /// What went wrong, in words for the user.
  final String message;

  @override
  String toString() => message;
}

/// Client of the notes API: lists and creates notes over HTTP.
///
/// It checks every response against the API contract (`api/openapi/v1.yml`)
/// and reports one that breaks it instead of showing wrong data.
class NotesApi {
  /// Creates a client of the API at [baseUrl] that gives up after [timeout].
  new(this.baseUrl, {this.timeout = const Duration(seconds: 5)});

  /// Where the API listens.
  final Uri baseUrl;

  /// How long to wait for an answer.
  final Duration timeout;

  /// Returns the titles of all notes, oldest first.
  Future<List<String>> list() async {
    final body = await _send('GET', 200);
    if (body is! List) throw _unexpected('the list of notes is not a list');
    return [
      for (final (index, note) in body.indexed) _title(note, 'note ${index + 1}'),
    ];
  }

  /// Creates a note with [title].
  Future<void> create(String title) async {
    _title(await _send('POST', 201, payload: {'title': title}), 'the new note');
  }

  /// Checks a note against the API contract and returns its title.
  String _title(Object? note, String which) {
    if (note
        case {
          'id': int _,
          'title': final String title,
          'created_at': final String created,
        } when DateTime.tryParse(created) != null) {
      return title;
    }
    throw _unexpected(
      '$which does not have an integer "id", a text "title" and a '
      '"created_at" date',
    );
  }

  ApiException _unexpected(String detail) => ApiException(
    'Unexpected API response: $detail. '
    "Check that $baseUrl is this app's API, in a matching version.",
  );

  Future<Object?> _send(String method, int expected, {Object? payload}) async {
    final client = HttpClient();
    try {
      return await () async {
        final request = await client.openUrl(method, baseUrl.resolve('/notes'));
        if (payload != null) {
          request.headers.contentType = ContentType.json;
          request.add(utf8.encode(jsonEncode(payload)));
        }
        final response = await request.close();
        final text = await response.transform(utf8.decoder).join();
        if (response.statusCode != expected) {
          throw ApiException(_describe(response.statusCode, text));
        }
        return jsonDecode(text) as Object?;
      }().timeout(timeout);
    } on IOException {
      throw ApiException('Cannot reach the API at $baseUrl');
    } on TimeoutException {
      throw ApiException('The API at $baseUrl did not answer in time');
    } on FormatException {
      throw _unexpected('it is not valid JSON');
    } finally {
      client.close(force: true);
    }
  }

  String _describe(int status, String text) {
    try {
      if (jsonDecode(text) case {'errors': final List<Object?> errors}) {
        return errors.join(', ');
      }
    } on FormatException {
      // Not JSON: the generic message below is all there is to say.
    }
    return 'The API answered with status $status';
  }
}
