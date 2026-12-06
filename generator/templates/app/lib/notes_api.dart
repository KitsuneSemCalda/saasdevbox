import 'dart:async';
import 'dart:convert';
import 'dart:io';

class ApiException implements Exception {
  const ApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class NotesApi {
  NotesApi(this.baseUrl, {this.timeout = const Duration(seconds: 5)});

  final Uri baseUrl;
  final Duration timeout;

  Future<List<String>> list() async {
    final body = await _send('GET', 200);
    if (body is! List) throw _unexpected('the list of notes is not a list');
    return [for (final (index, note) in body.indexed) _title(note, 'note ${index + 1}')];
  }

  Future<void> create(String title) async {
    _title(await _send('POST', 201, payload: {'title': title}), 'the new note');
  }

  /// Checks a note against the API contract and returns its title.
  String _title(Object? note, String which) {
    if (note
        case {'id': int _, 'title': final String title, 'created_at': final String created}
        when DateTime.tryParse(created) != null) {
      return title;
    }
    throw _unexpected('$which does not have an integer "id", a text "title" and a "created_at" date');
  }

  ApiException _unexpected(String detail) => ApiException(
        'Unexpected API response: $detail. Check that $baseUrl is this app\'s API, in a matching version.',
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
      }()
          .timeout(timeout);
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
      final errors = (jsonDecode(text) as Map)['errors'] as List;
      return errors.join(', ');
    } catch (_) {
      return 'The API answered with status $status';
    }
  }
}
