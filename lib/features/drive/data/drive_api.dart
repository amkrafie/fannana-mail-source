import 'dart:io';
import 'dart:math' as math;

import 'package:dio/dio.dart';

/// Fannana: Mailflare's Drive, from the app.
///
/// Mailflare advertises Drive to the app's device key in the JMAP session
/// (`net:fannana:params:jmap:drive` with `apiUrl`, see `DriveCapability`), and
/// its Drive routes take that same device key as the Basic or Bearer
/// password, so these calls go through the app's authenticated [Dio].
enum DriveSection { my, shared, trash }

class DriveItem {
  final String id;
  final bool isFolder;
  final String name;
  final int size;
  final String contentType;
  final String? parentId;
  final String ownerName;
  final String role;
  final bool shared;
  final String? linkToken;
  final DateTime? trashedAt;
  final DateTime updatedAt;

  /// An email attachment that Drive lists (in the trash, say); it has no Drive item behind it.
  final bool isAttachment;

  const DriveItem({
    required this.id,
    required this.isFolder,
    required this.name,
    required this.size,
    required this.contentType,
    required this.parentId,
    required this.ownerName,
    required this.role,
    required this.shared,
    required this.linkToken,
    required this.trashedAt,
    required this.updatedAt,
    this.isAttachment = false,
  });

  bool get canEdit => role == 'owner' || role == 'edit';
  bool get isOwner => role == 'owner';

  factory DriveItem.fromJson(Map<String, dynamic> json) => DriveItem(
        id: json['id'] as String,
        isFolder: json['kind'] == 'folder',
        name: (json['name'] as String?) ?? '',
        size: (json['size'] as num?)?.toInt() ?? 0,
        contentType: (json['contentType'] as String?) ?? 'application/octet-stream',
        parentId: json['parentId'] as String?,
        ownerName: (json['ownerName'] as String?) ?? '',
        role: (json['role'] as String?) ?? 'view',
        shared: json['shared'] == true,
        linkToken: json['linkToken'] as String?,
        trashedAt: _date(json['trashedAt']),
        updatedAt: _date(json['updatedAt']) ?? DateTime.fromMillisecondsSinceEpoch(0),
        isAttachment: json['source'] is Map,
      );

  DriveItem copyWith({String? name, String? linkToken, bool clearLink = false}) => DriveItem(
        id: id,
        isFolder: isFolder,
        name: name ?? this.name,
        size: size,
        contentType: contentType,
        parentId: parentId,
        ownerName: ownerName,
        role: role,
        shared: clearLink ? false : (linkToken != null || shared),
        linkToken: clearLink ? null : (linkToken ?? this.linkToken),
        trashedAt: trashedAt,
        updatedAt: updatedAt,
        isAttachment: isAttachment,
      );

  static DateTime? _date(dynamic value) => value is String ? DateTime.tryParse(value) : null;
}

class DriveCrumb {
  final String id;
  final String name;
  const DriveCrumb(this.id, this.name);
}

class DriveListing {
  final List<DriveItem> items;
  final List<DriveCrumb> path;
  final String role;
  final int storageUsed;
  final int? storageLimit;

  const DriveListing({
    required this.items,
    required this.path,
    required this.role,
    required this.storageUsed,
    required this.storageLimit,
  });

  bool get canEdit => role == 'owner' || role == 'edit';

  factory DriveListing.fromJson(Map<String, dynamic> json) {
    final items = ((json['items'] as List?) ?? const [])
        .whereType<Map>()
        .map((item) => DriveItem.fromJson(Map<String, dynamic>.from(item)))
        .toList();
    items.sort(DriveListing.compare);
    return DriveListing(
      items: items,
      path: ((json['path'] as List?) ?? const [])
          .whereType<Map>()
          .map((crumb) => DriveCrumb('${crumb['id']}', '${crumb['name']}'))
          .toList(),
      role: (json['role'] as String?) ?? 'view',
      storageUsed: (json['storageUsed'] as num?)?.toInt() ?? 0,
      storageLimit: (json['storageLimit'] as num?)?.toInt(),
    );
  }

  /// Folders first, then by name.
  static int compare(DriveItem a, DriveItem b) {
    if (a.isFolder != b.isFolder) return a.isFolder ? -1 : 1;
    return a.name.toLowerCase().compareTo(b.name.toLowerCase());
  }
}

/// A Drive error with the server's own message when it gave one.
class DriveException implements Exception {
  final int? statusCode;
  final String? message;
  const DriveException(this.statusCode, this.message);

  bool get isUnauthorized => statusCode == 401;
  bool get isTooLarge => statusCode == 413;

  @override
  String toString() => 'DriveException($statusCode, $message)';
}

typedef DriveProgress = void Function(int sent, int total);

class DriveApi {
  DriveApi(this._dio, String apiUrl) : apiUrl = Uri.parse(apiUrl.endsWith('/') ? apiUrl.substring(0, apiUrl.length - 1) : apiUrl);

  final Dio _dio;
  final Uri apiUrl;

  /// The public link of a shared item, on the server's own host.
  Uri publicLink(String linkToken) => apiUrl.resolve('/d/$linkToken');

  Uri _url(String path, [Map<String, String>? query]) {
    final uri = Uri.parse('$apiUrl$path');
    return query == null || query.isEmpty ? uri : uri.replace(queryParameters: query);
  }

  static Options _json() => Options(
        contentType: Headers.jsonContentType,
        responseType: ResponseType.json,
        headers: {HttpHeaders.acceptHeader: 'application/json'},
      );

  Future<Map<String, dynamic>> _send(Future<Response<dynamic>> Function() call) async {
    try {
      final response = await call();
      final data = response.data;
      return data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{};
    } on DioException catch (error) {
      final data = error.response?.data;
      final message = data is Map && data['error'] is String ? data['error'] as String : null;
      throw DriveException(error.response?.statusCode, message);
    }
  }

  Future<DriveListing> list({DriveSection view = DriveSection.my, String? parentId, String? query}) async {
    final params = <String, String>{
      if (parentId != null) 'parent': parentId else 'view': view.name,
      if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
    };
    final json = await _send(() => _dio.getUri(_url('/items', params), options: _json()));
    return DriveListing.fromJson(json);
  }

  Future<DriveItem> createFolder(String name, {String? parentId}) async {
    final json = await _send(() => _dio.postUri(_url('/items'), data: {'name': name, if (parentId != null) 'parentId': parentId}, options: _json()));
    return DriveItem.fromJson(Map<String, dynamic>.from(json['item'] as Map));
  }

  Future<DriveItem> rename(String id, String name) async {
    final json = await _send(() => _dio.patchUri(_url('/items/$id'), data: {'name': name}, options: _json()));
    return DriveItem.fromJson(Map<String, dynamic>.from(json['item'] as Map));
  }

  Future<void> setTrashed(String id, bool trashed) =>
      _send(() => _dio.patchUri(_url('/items/$id'), data: {'trashed': trashed}, options: _json()));

  /// Only for an item already in the trash.
  Future<void> deleteForever(String id) => _send(() => _dio.deleteUri(_url('/items/$id'), options: _json()));

  /// Turns the public link on or off; answers the link token, or null when off.
  Future<String?> setLink(String id, bool enabled) async {
    final json = await _send(() => _dio.postUri(_url('/items/$id/link'), data: {'enabled': enabled}, options: _json()));
    return json['linkToken'] as String?;
  }

  /// Saves the file's bytes to [savePath].
  Future<void> download(DriveItem item, String savePath, {DriveProgress? onProgress, CancelToken? cancelToken}) async {
    final path = item.isAttachment ? '/attachments/${item.id}/content' : '/items/${item.id}/content';
    try {
      await _dio.downloadUri(
        _url(path, {'download': '1'}),
        savePath,
        cancelToken: cancelToken,
        onReceiveProgress: onProgress,
      );
    } on DioException catch (error) {
      throw DriveException(error.response?.statusCode, null);
    }
  }

  /// Uploads a file in the parts Mailflare asks for (raw PUTs, as its runtime
  /// refuses large multipart bodies). Picking the same file again resumes.
  Future<DriveItem> upload(
    File file, {
    required String name,
    required String contentType,
    String? parentId,
    DriveProgress? onProgress,
    CancelToken? cancelToken,
  }) async {
    final size = await file.length();
    final modified = (await file.lastModified()).millisecondsSinceEpoch;
    final start = await _send(() => _dio.postUri(
          _url('/upload'),
          data: {
            'name': name,
            'size': size,
            'contentType': contentType,
            'fingerprint': '$name:$size:$modified',
            if (parentId != null) 'parentId': parentId,
          },
          options: _json(),
          cancelToken: cancelToken,
        ));
    if (start['complete'] == true && start['item'] is Map) {
      onProgress?.call(size, size);
      return DriveItem.fromJson(Map<String, dynamic>.from(start['item'] as Map));
    }

    final id = start['id'] as String;
    final partSize = (start['partSize'] as num).toInt();
    final parts = (start['parts'] as num).toInt();
    final done = ((start['uploaded'] as List?) ?? const []).map((part) => (part as num).toInt()).toSet();
    var sent = done.length * partSize;
    onProgress?.call(math.min(sent, size), size);

    final handle = await file.open();
    try {
      for (var part = 1; part <= parts; part++) {
        if (done.contains(part)) continue;
        final offset = (part - 1) * partSize;
        final length = DriveApi.partLength(size: size, partSize: partSize, part: part);
        await handle.setPosition(offset);
        final bytes = await handle.read(length);
        await _send(() => _dio.putUri(
              _url('/upload/$id', {'part': '$part'}),
              data: Stream.fromIterable([bytes]),
              options: Options(
                contentType: 'application/octet-stream',
                responseType: ResponseType.json,
                headers: {
                  HttpHeaders.contentLengthHeader: length,
                  HttpHeaders.acceptHeader: 'application/json',
                },
              ),
              cancelToken: cancelToken,
            ));
        sent += length;
        onProgress?.call(math.min(sent, size), size);
      }
    } finally {
      await handle.close();
    }

    final finished = await _send(() => _dio.postUri(_url('/upload/$id'), options: _json(), cancelToken: cancelToken));
    return DriveItem.fromJson(Map<String, dynamic>.from(finished['item'] as Map));
  }

  /// Every part has [partSize] bytes but the last, which has the rest.
  static int partLength({required int size, required int partSize, required int part}) {
    final parts = (size / partSize).ceil();
    return part < parts ? partSize : size - (parts - 1) * partSize;
  }
}
