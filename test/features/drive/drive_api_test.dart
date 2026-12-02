// Fannana: Drive from the app (DriveApi, DriveCapability), against a fake
// Mailflare Drive API.
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jmap_dart_client/jmap/core/capability/default_capability.dart';
import 'package:jmap_dart_client/jmap/core/session/session.dart';
import 'package:jmap_dart_client/jmap/core/state.dart';
import 'package:jmap_dart_client/jmap/core/user_name.dart';
import 'package:tmail_ui_user/features/drive/data/drive_api.dart';
import 'package:tmail_ui_user/features/drive/domain/drive_capability.dart';
import 'package:tmail_ui_user/features/drive/presentation/drive_format.dart';

Map<String, dynamic> _item(String id, {String kind = 'file', String name = 'a.txt', int size = 3, String role = 'owner', String? linkToken, Map<String, dynamic>? source}) => {
      'id': id,
      'kind': kind,
      'name': name,
      'size': size,
      'contentType': kind == 'folder' ? 'application/x-directory' : 'text/plain',
      'parentId': null,
      'ownerId': 'u1',
      'ownerName': 'Store Review',
      'ownerHasAvatar': false,
      'role': role,
      'shared': linkToken != null,
      'linkToken': linkToken,
      'trashedAt': null,
      'updatedAt': '2026-10-28T10:00:00.000Z',
      if (source != null) 'source': source,
    };

void main() {
  late HttpServer server;
  late DriveApi api;
  final seen = <Map<String, dynamic>>[];
  final parts = <int, List<int>>{};

  setUp(() async {
    seen.clear();
    parts.clear();
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    api = DriveApi(Dio(), 'http://127.0.0.1:${server.port}/api/drive/');
    server.listen((req) async {
      final bytes = await req.fold<List<int>>(<int>[], (all, chunk) => all..addAll(chunk));
      final raw = req.headers.contentType?.mimeType == 'application/json' ? utf8.decode(bytes) : '';
      final body = raw.isEmpty ? <String, dynamic>{} : jsonDecode(raw) as Map<String, dynamic>;
      seen.add({'method': req.method, 'path': req.uri.path, 'query': req.uri.queryParameters, 'body': body});
      void send(int status, Object json) {
        req.response
          ..statusCode = status
          ..headers.contentType = ContentType.json
          ..write(jsonEncode(json));
        req.response.close();
      }

      final path = req.uri.path;
      if (path == '/api/drive/items' && req.method == 'GET') {
        return send(200, {
          'items': [_item('drv_b', name: 'b.txt'), _item('drv_f', kind: 'folder', name: 'Zed'), _item('att_1', name: 'invoice.pdf', role: 'view', source: {'messageId': 'm1'})],
          'path': [{'id': 'drv_f', 'name': 'Zed'}],
          'role': 'owner',
          'storageUsed': 2048,
          'storageLimit': null,
        });
      }
      if (path == '/api/drive/items' && req.method == 'POST') return send(200, {'item': _item('drv_new', kind: 'folder', name: body['name'] as String)});
      if (path == '/api/drive/items/drv_b' && req.method == 'PATCH') {
        if (body['name'] == '') return send(400, {'error': 'Enter a name'});
        return send(200, {'item': _item('drv_b', name: (body['name'] as String?) ?? 'b.txt')});
      }
      if (path == '/api/drive/items/drv_b/link') return send(200, {'linkToken': body['enabled'] == true ? 'tok123' : null});
      if (path == '/api/drive/items/drv_b/content') {
        req.response
          ..statusCode = 200
          ..add(utf8.encode('hello'));
        return req.response.close();
      }
      if (path == '/api/drive/upload' && req.method == 'POST') {
        if (body['size'] == 0) return send(200, {'item': _item('drv_empty', size: 0), 'complete': true});
        return send(200, {'id': 'drv_up', 'partSize': 4, 'parts': 3, 'uploaded': [2]});
      }
      if (path == '/api/drive/upload/drv_up' && req.method == 'PUT') {
        final part = int.parse(req.uri.queryParameters['part']!);
        parts[part] = bytes;
        return send(200, {'partNumber': part, 'etag': 'e$part'});
      }
      if (path == '/api/drive/upload/drv_up' && req.method == 'POST') return send(200, {'item': _item('drv_up', name: 'up.bin', size: 10)});
      return send(404, {'error': 'Not found'});
    });
  });
  tearDown(() => server.close(force: true));

  test('lists a folder: folders first, then by name, attachments recognised', () async {
    final listing = await api.list(parentId: 'drv_f');
    expect(seen.single['query'], {'parent': 'drv_f'});
    expect(listing.items.map((item) => item.name), ['Zed', 'b.txt', 'invoice.pdf']);
    expect(listing.items.last.isAttachment, isTrue);
    expect(listing.items.last.canEdit, isFalse);
    expect(listing.path.single.name, 'Zed');
    expect(listing.storageUsed, 2048);
    expect(listing.canEdit, isTrue);
  });

  test('a section is listed by view, with a search when given', () async {
    await api.list(view: DriveSection.trash, query: '  inv ');
    expect(seen.single['query'], {'view': 'trash', 'q': 'inv'});
  });

  test('creates a folder, renames, and reports the server error', () async {
    expect((await api.createFolder('Clients', parentId: 'drv_f')).name, 'Clients');
    expect(seen.last['body'], {'name': 'Clients', 'parentId': 'drv_f'});
    expect((await api.rename('drv_b', 'c.txt')).name, 'c.txt');
    await expectLater(
      api.rename('drv_b', ''),
      throwsA(isA<DriveException>().having((e) => e.statusCode, 'status', 400).having((e) => e.message, 'message', 'Enter a name')),
    );
  });

  test('the public link is on the server host under /d/', () async {
    final token = await api.setLink('drv_b', true);
    expect(token, 'tok123');
    expect(api.publicLink(token!).toString(), 'http://127.0.0.1:${server.port}/d/tok123');
    expect(await api.setLink('drv_b', false), isNull);
  });

  test('downloads a file', () async {
    final dir = await Directory.systemTemp.createTemp('drive-test');
    final path = '${dir.path}/b.txt';
    await api.download(_itemFromJson(_item('drv_b')), path);
    expect(await File(path).readAsString(), 'hello');
    expect(seen.single['query'], {'download': '1'});
    await dir.delete(recursive: true);
  });

  test('uploads in parts, skipping the ones already sent, then finishes', () async {
    final dir = await Directory.systemTemp.createTemp('drive-test');
    final file = File('${dir.path}/up.bin')..writeAsBytesSync(List.generate(10, (i) => i));
    final progress = <int>[];
    final item = await api.upload(file, name: 'up.bin', contentType: 'application/octet-stream', onProgress: (sent, _) => progress.add(sent));
    expect(item.id, 'drv_up');
    expect(parts.keys.toList()..sort(), [1, 3]);
    expect(parts[1], [0, 1, 2, 3]);
    expect(parts[3], [8, 9]);
    expect(progress.last, 10);
    expect(seen.last['method'], 'POST');
    expect(seen.last['path'], '/api/drive/upload/drv_up');
    await dir.delete(recursive: true);
  });

  test('an empty file is stored at once', () async {
    final dir = await Directory.systemTemp.createTemp('drive-test');
    final file = File('${dir.path}/empty.txt')..writeAsBytesSync([]);
    final item = await api.upload(file, name: 'empty.txt', contentType: 'text/plain');
    expect(item.id, 'drv_empty');
    expect(seen.length, 1);
    await dir.delete(recursive: true);
  });

  test('part lengths add up to the file', () {
    expect(DriveApi.partLength(size: 10, partSize: 4, part: 1), 4);
    expect(DriveApi.partLength(size: 10, partSize: 4, part: 3), 2);
    expect(DriveApi.partLength(size: 8, partSize: 4, part: 2), 4);
  });

  test('the capability gives the Drive URL only when the server lists it', () {
    Session session(Map<String, dynamic>? drive) => Session(
          {if (drive != null) DriveCapability.identifier: DefaultCapability(drive)},
          {},
          {},
          UserName('store-review@fannana.net'),
          Uri.parse('https://mail.fannana.net/jmap/api'),
          Uri.parse('https://mail.fannana.net/jmap/download'),
          Uri.parse('https://mail.fannana.net/jmap/upload'),
          Uri.parse('https://mail.fannana.net/jmap/eventsource'),
          State('s'),
        );
    expect(DriveCapability.apiUrl(session({'apiUrl': 'https://mail.fannana.net/api/drive'})), 'https://mail.fannana.net/api/drive');
    expect(DriveCapability.apiUrl(session(null)), isNull);
    expect(DriveCapability.apiUrl(session({'apiUrl': 'javascript:alert(1)'})), isNull);
    expect(DriveCapability.apiUrl(null), isNull);
  });

  test('sizes and file names', () {
    expect(DriveFormat.size(500), '500 B');
    expect(DriveFormat.size(1536), '1.5 KB');
    expect(DriveFormat.size(10 * 1024 * 1024), '10 MB');
    expect(DriveFormat.safeFileName('../a/b:c.txt'), '.._a_b_c.txt');
    expect(DriveFormat.safeFileName('..'), 'file');
  });
}

DriveItem _itemFromJson(Map<String, dynamic> json) => DriveItem.fromJson(json);
