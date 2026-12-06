import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:__NAME__/notes_api.dart';

void main() {
  Future<NotesApi> serve(int status, String body) async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) {
      request.response
        ..statusCode = status
        ..write(body)
        ..close();
    });
    addTearDown(() => server.close(force: true));
    return NotesApi(Uri.parse('http://127.0.0.1:${server.port}'));
  }

  Matcher fails(String text) =>
      throwsA(isA<ApiException>().having((e) => e.message, 'message', contains(text)));

  const note = '{"id":1,"title":"First","created_at":"2026-12-05T10:00:00.000Z"}';

  test('lists titles', () async {
    final api = await serve(200, '[$note]');
    expect(await api.list(), ['First']);
  });

  test('reports validation errors', () async {
    final api = await serve(422, '{"errors":["Title can\'t be blank"]}');
    await expectLater(api.create(''), fails("Title can't be blank"));
  });

  test('reports a response that is not JSON', () async {
    final api = await serve(200, '<html>');
    await expectLater(api.list(), fails('Unexpected API response'));
  });

  test('reports a list that is not a list', () async {
    final api = await serve(200, '{"title":"First"}');
    await expectLater(api.list(), fails('not a list'));
  });

  test('reports which list entry breaks the contract', () async {
    for (final bad in [
      'null',
      '"First"',
      '{}',
      '{"id":"2","title":"Second","created_at":"2026-12-05T10:00:00Z"}',
      '{"id":2,"title":null,"created_at":"2026-12-05T10:00:00Z"}',
      '{"id":2,"title":7,"created_at":"2026-12-05T10:00:00Z"}',
      '{"id":2,"title":"Second"}',
      '{"id":2,"title":"Second","created_at":"yesterday"}',
    ]) {
      final api = await serve(200, '[$note,$bad]');
      await expectLater(api.list(), fails('note 2'), reason: bad);
    }
  });

  test('reports a created note that breaks the contract', () async {
    final api = await serve(201, '{"id":1}');
    await expectLater(api.create('First'), fails('the new note'));
  });

  test('reports an unavailable API', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final url = Uri.parse('http://127.0.0.1:${server.port}');
    await server.close();
    await expectLater(NotesApi(url).list(), fails('Cannot reach the API'));
  });
}
