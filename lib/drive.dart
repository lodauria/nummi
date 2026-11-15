// Google Drive REST v3 client for the backup files. With the drive.file scope Nummi only
// sees the files and folders it created itself.

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

/// A backup file in the Nummi folder.
class DriveFile {
  final String id;
  final String name;
  final int size;
  final DateTime created;
  const DriveFile({required this.id, required this.name, required this.size, required this.created});
}

enum DriveErrorKind { offline, unauthorized, other }

class DriveError implements Exception {
  final DriveErrorKind kind;
  final String message;
  DriveError(this.kind, this.message);
  @override
  String toString() => message;
}

/// The person closed Google's account or consent screen.
class DriveCancelled implements Exception {}

/// Another Drive backup is running.
class DriveBusy implements Exception {}

/// Calls Drive with an OAuth access token for the drive.file scope.
class DriveClient {
  static const folderName = 'Nummi';
  static const _folderMime = 'application/vnd.google-apps.folder';
  static const _host = 'www.googleapis.com';
  final http.Client _http;
  final String _token;

  /// Longest wait for an answer (uploads get twice as long): a stalled request fails as offline.
  final Duration timeout;
  DriveClient(this._http, this._token, {this.timeout = const Duration(seconds: 60)});

  Map<String, String> get _auth => {'Authorization': 'Bearer $_token'};

  Future<http.Response> _send(Future<http.Response> Function() call, {Duration? timeout}) async {
    final http.Response r;
    try {
      r = await call().timeout(timeout ?? this.timeout);
    } on TimeoutException {
      throw DriveError(DriveErrorKind.offline, 'timeout');
    } on IOException catch (e) {
      // SocketException, HandshakeException / TlsException, ...
      throw DriveError(DriveErrorKind.offline, '${e.runtimeType}');
    } on http.ClientException catch (e) {
      throw DriveError(DriveErrorKind.offline, e.message);
    }
    if (r.statusCode < 300) return r;
    final scope = r.body.contains('insufficientPermissions') || r.body.contains('ACCESS_TOKEN_SCOPE_INSUFFICIENT');
    final kind = r.statusCode == 401 || (r.statusCode == 403 && scope) ? DriveErrorKind.unauthorized : DriveErrorKind.other;
    throw DriveError(kind, _errorMessage(r));
  }

  static String _errorMessage(http.Response r) {
    try {
      final m = (jsonDecode(r.body) as Map<String, dynamic>)['error']?['message'];
      if (m is String && m.isNotEmpty) return 'HTTP ${r.statusCode}: $m';
    } catch (_) {
      // not a JSON error body
    }
    return 'HTTP ${r.statusCode}';
  }

  /// Reads a successful answer; a body that is not what Drive documents becomes a DriveError.
  static T _parse<T>(http.Response r, T Function(Map<String, dynamic> json) read) {
    try {
      return read(jsonDecode(r.body) as Map<String, dynamic>);
    } catch (e) {
      throw DriveError(DriveErrorKind.other, 'HTTP ${r.statusCode}: ${e.runtimeType}');
    }
  }

  static String _id(http.Response r) => _parse(r, (j) => j['id'] as String);

  static List<Map<String, dynamic>> _files(Map<String, dynamic> j) => (j['files'] as List).cast<Map<String, dynamic>>();

  /// Id of the "Nummi" folder in the Drive root, created when missing.
  Future<String> findOrCreateFolder() async {
    final q = "name = '$folderName' and mimeType = '$_folderMime' and trashed = false and 'root' in parents";
    final r = await _send(() => _http.get(Uri.https(_host, '/drive/v3/files', {'q': q, 'fields': 'files(id)', 'spaces': 'drive'}), headers: _auth));
    final found = _parse(r, (j) => [for (final f in _files(j)) f['id'] as String]);
    if (found.isNotEmpty) return found.first;
    final c = await _send(() => _http.post(
          Uri.https(_host, '/drive/v3/files', {'fields': 'id'}),
          headers: {..._auth, 'Content-Type': 'application/json; charset=UTF-8'},
          body: jsonEncode({'name': folderName, 'mimeType': _folderMime}),
        ));
    return _id(c);
  }

  /// Uploads [bytes] as [name] into [folderId]; returns the new file id.
  Future<String> upload(String folderId, String name, Uint8List bytes) async {
    final boundary = 'nummi-${Random.secure().nextInt(1 << 32).toRadixString(16)}${Random.secure().nextInt(1 << 32).toRadixString(16)}';
    final meta = jsonEncode({'name': name, 'parents': [folderId], 'mimeType': 'application/octet-stream'});
    final body = (BytesBuilder(copy: false)
          ..add(utf8.encode('--$boundary\r\nContent-Type: application/json; charset=UTF-8\r\n\r\n$meta\r\n'))
          ..add(utf8.encode('--$boundary\r\nContent-Type: application/octet-stream\r\n\r\n'))
          ..add(bytes)
          ..add(utf8.encode('\r\n--$boundary--\r\n')))
        .takeBytes();
    final r = await _send(() => _http.post(
          Uri.https(_host, '/upload/drive/v3/files', {'uploadType': 'multipart', 'fields': 'id'}),
          headers: {..._auth, 'Content-Type': 'multipart/related; boundary=$boundary'},
          body: body,
        ), timeout: timeout * 2);
    return _id(r);
  }

  /// Backup files (.nummi) in [folderId], newest first.
  Future<List<DriveFile>> list(String folderId) async {
    final r = await _send(() => _http.get(
          Uri.https(_host, '/drive/v3/files', {
            'q': "'$folderId' in parents and trashed = false",
            'fields': 'files(id,name,size,createdTime)',
            'orderBy': 'createdTime desc',
            'pageSize': '100',
            'spaces': 'drive',
          }),
          headers: _auth,
        ));
    return _parse(r, (j) => [
          for (final f in _files(j))
            if ((f['name'] as String).endsWith('.nummi'))
              DriveFile(
                id: f['id'] as String,
                name: f['name'] as String,
                size: int.tryParse('${f['size']}') ?? 0,
                created: DateTime.parse(f['createdTime'] as String).toLocal(),
              ),
        ]);
  }

  Future<Uint8List> download(String fileId) async {
    final r = await _send(() => _http.get(Uri.https(_host, '/drive/v3/files/$fileId', {'alt': 'media'}), headers: _auth));
    return r.bodyBytes;
  }

  Future<void> delete(String fileId) => _send(() => _http.delete(Uri.https(_host, '/drive/v3/files/$fileId'), headers: _auth));
}
