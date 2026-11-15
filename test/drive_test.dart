import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:nummi/drive.dart';

bool _contains(List<int> hay, List<int> needle) {
  for (var i = 0; i + needle.length <= hay.length; i++) {
    var ok = true;
    for (var j = 0; j < needle.length && ok; j++) {
      ok = hay[i + j] == needle[j];
    }
    if (ok) return true;
  }
  return false;
}

void main() {
  test('finds the Nummi folder', () async {
    final c = DriveClient(MockClient((r) async {
      expect(r.headers['Authorization'], 'Bearer tok');
      expect(r.method, 'GET');
      expect(r.url.path, '/drive/v3/files');
      expect(r.url.queryParameters['q'], contains("name = 'Nummi'"));
      expect(r.url.queryParameters['q'], contains('trashed = false'));
      return http.Response('{"files":[{"id":"F1"}]}', 200);
    }), 'tok');
    expect(await c.findOrCreateFolder(), 'F1');
  });

  test('creates the folder when missing', () async {
    final calls = <String>[];
    final c = DriveClient(MockClient((r) async {
      calls.add(r.method);
      if (r.method == 'GET') return http.Response('{"files":[]}', 200);
      expect(jsonDecode(r.body), {'name': 'Nummi', 'mimeType': 'application/vnd.google-apps.folder'});
      return http.Response('{"id":"NEW"}', 200);
    }), 'tok');
    expect(await c.findOrCreateFolder(), 'NEW');
    expect(calls, ['GET', 'POST']);
  });

  test('uploads the bytes with a multipart request', () async {
    final payload = Uint8List.fromList([0x4E, 0x4D, 0x42, 0x31, 0, 255, 13, 10, 7]);
    final c = DriveClient(MockClient((r) async {
      expect(r.url.path, '/upload/drive/v3/files');
      expect(r.url.queryParameters['uploadType'], 'multipart');
      final type = r.headers['content-type']!;
      expect(type, startsWith('multipart/related; boundary='));
      final text = latin1.decode(r.bodyBytes);
      expect(text, contains('"name":"b.nummi"'));
      expect(text, contains('"parents":["F1"]'));
      expect(_contains(r.bodyBytes, payload), isTrue);
      expect(text.trimRight(), endsWith('--${type.split('boundary=').last}--'));
      return http.Response('{"id":"U1"}', 200);
    }), 'tok');
    expect(await c.upload('F1', 'b.nummi', payload), 'U1');
  });

  test('lists only backup files', () async {
    final c = DriveClient(MockClient((r) async {
      expect(r.url.queryParameters['q'], "'F1' in parents and trashed = false");
      return http.Response(
          jsonEncode({
            'files': [
              {'id': 'a', 'name': 'Nummi_Backup_2026-11-15_2130.nummi', 'size': '2048', 'createdTime': '2026-11-15T20:30:00.000Z'},
              {'id': 'b', 'name': 'notes.txt', 'size': '5', 'createdTime': '2026-11-14T10:00:00.000Z'},
            ]
          }),
          200);
    }), 'tok');
    final files = await c.list('F1');
    expect(files.map((f) => f.id), ['a']);
    expect(files.first.size, 2048);
    expect(files.first.created, DateTime.utc(2026, 11, 15, 20, 30).toLocal());
  });

  test('downloads and deletes', () async {
    final seen = <String>[];
    final c = DriveClient(MockClient((r) async {
      seen.add('${r.method} ${r.url.path} ${r.url.queryParameters['alt'] ?? ''}'.trim());
      return r.method == 'GET' ? http.Response.bytes([1, 2, 3], 200) : http.Response('', 204);
    }), 'tok');
    expect(await c.download('X'), [1, 2, 3]);
    await c.delete('X');
    expect(seen, ['GET /drive/v3/files/X media', 'DELETE /drive/v3/files/X']);
  });

  test('errors', () async {
    Future<DriveError> errorOf(MockClient m) async {
      try {
        await DriveClient(m, 'tok').findOrCreateFolder();
      } on DriveError catch (e) {
        return e;
      }
      throw StateError('no DriveError');
    }

    expect((await errorOf(MockClient((_) async => http.Response('{}', 401)))).kind, DriveErrorKind.unauthorized);
    expect((await errorOf(MockClient((_) async => http.Response('{"error":{"errors":[{"reason":"insufficientPermissions"}]}}', 403)))).kind, DriveErrorKind.unauthorized);
    final other = await errorOf(MockClient((_) async => http.Response('{"error":{"message":"Backend Error"}}', 500)));
    expect(other.kind, DriveErrorKind.other);
    expect(other.message, 'HTTP 500: Backend Error');
    expect((await errorOf(MockClient((_) async => throw http.ClientException('no route')))).kind, DriveErrorKind.offline);
    expect((await errorOf(MockClient((_) async => throw const HandshakeException('bad certificate')))).kind, DriveErrorKind.offline);
    expect((await errorOf(MockClient((_) async => throw const FileSystemException('io')))).kind, DriveErrorKind.offline);
  });

  test('a request that never answers fails as offline', () async {
    final c = DriveClient(MockClient((_) => Completer<http.Response>().future), 'tok', timeout: const Duration(milliseconds: 20));
    await expectLater(c.findOrCreateFolder(), throwsA(isA<DriveError>().having((e) => e.kind, 'kind', DriveErrorKind.offline)));
    await expectLater(c.upload('F1', 'b.nummi', Uint8List(1)), throwsA(isA<DriveError>().having((e) => e.kind, 'kind', DriveErrorKind.offline)));
  });

  test('an unexpected answer on success is a DriveError', () async {
    final notJson = DriveClient(MockClient((_) async => http.Response('not json', 200)), 'tok');
    await expectLater(notJson.upload('F1', 'b.nummi', Uint8List(1)), throwsA(isA<DriveError>().having((e) => e.kind, 'kind', DriveErrorKind.other)));
    final wrongShape = DriveClient(MockClient((_) async => http.Response('{"files":5}', 200)), 'tok');
    await expectLater(wrongShape.list('F1'), throwsA(isA<DriveError>().having((e) => e.kind, 'kind', DriveErrorKind.other)));
  });
}
