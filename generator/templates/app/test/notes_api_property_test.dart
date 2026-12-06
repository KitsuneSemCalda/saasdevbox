import 'dart:convert';
import 'dart:io';

import 'package:__NAME__/notes_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kiri_check/kiri_check.dart';

/// Properties that must hold for any title, not only the ones someone thought
/// of: any text, including quotes, newlines and emoji.
void main() {
  late HttpServer server;
  late NotesApi api;
  var seen = '';

  setUp(() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0)
      ..listen((request) async {
        final sent = jsonDecode(await utf8.decoder.bind(request).join());
        seen = (sent as Map<String, Object?>)['title']! as String;
        final response = request.response
          ..statusCode = 201
          ..headers.contentType = ContentType.json
          ..write(
            jsonEncode({
              'id': 1,
              'title': seen,
              'created_at': '2026-12-05T10:00:00.000Z',
            }),
          );
        await response.close();
      });
    api = NotesApi(Uri.parse('http://127.0.0.1:${server.port}'));
  });

  tearDown(() => server.close(force: true));

  property('any title reaches the API unchanged', () {
    // Spaces at both ends are the usual casualty of well-meant "cleaning".
    forAll(string(maxLength: 200), (title) async {
      final padded = ' $title	';
      await api.create(padded);
      expect(seen, padded);
    }, maxExamples: 50);
  });
}
