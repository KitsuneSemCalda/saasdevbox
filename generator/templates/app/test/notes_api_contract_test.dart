import 'dart:convert';
import 'dart:io';

import 'package:__NAME__/notes_api.dart';
import 'package:api_validator/api_validator.dart';
import 'package:flutter_test/flutter_test.dart';

/// The fake API of these tests must agree with `api/openapi/v1.yml`, which the
/// API's own specs generate and check. Otherwise the tests would keep passing
/// against answers the real API never gives.
void main() {
  late ApiValidator contract;

  setUpAll(() async {
    contract = ApiValidator(
      await OpenApiSpec.fromFile('../api/openapi/v1.yml'),
    );
  });

  /// Serves [status] and [body] and checks every exchange with the contract.
  Future<NotesApi> serve(int status, Object body) async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      final sent = await utf8.decoder.bind(request).join();
      final text = jsonEncode(body);
      contract.check(
        Exchange(
          request: ExchangeRequest(
            method: request.method,
            uri: request.requestedUri,
            headers: {
              if (request.headers.contentType case final type?)
                'content-type': type.mimeType,
            },
            body: sent.isEmpty ? null : sent,
          ),
          response: ExchangeResponse(
            statusCode: status,
            headers: const {'content-type': 'application/json'},
            body: text,
          ),
        ),
      );
      request.response
        ..statusCode = status
        ..headers.contentType = ContentType.json
        ..write(text);
      await request.response.close();
    });
    addTearDown(() => server.close(force: true));
    return NotesApi(Uri.parse('http://127.0.0.1:${server.port}'));
  }

  tearDown(() {
    contract.verify();
  });

  const note = {
    'id': 1,
    'title': 'First',
    'created_at': '2026-12-05T10:00:00.000Z',
  };

  test('listing sends and receives what the contract describes', () async {
    final api = await serve(200, [note]);
    expect(await api.list(), ['First']);
  });

  test('creating sends and receives what the contract describes', () async {
    final api = await serve(201, note);
    await api.create('First');
  });

  test('a rejected note is described by the contract', () async {
    final api = await serve(422, {
      'errors': ["Title can't be blank"],
    });
    await expectLater(api.create(''), throwsA(isA<ApiException>()));
  });

  test('the checker does reject an answer the contract does not allow', () {
    final result = contract.check(
      Exchange(
        request: ExchangeRequest(
          method: 'GET',
          uri: Uri.parse('http://127.0.0.1/notes'),
        ),
        response: ExchangeResponse(
          statusCode: 200,
          headers: const {'content-type': 'application/json'},
          body: '[{"id":"1"}]',
        ),
      ),
    );
    expect(result.isValid, isFalse);
    // The violation was recorded on purpose: report it, which also clears it.
    expect(contract.verify, throwsA(isA<ApiValidationException>()));
  });
}
