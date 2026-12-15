import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:http_parser/http_parser.dart';

class ApiService {
  static const _configuredBaseUrl = String.fromEnvironment('API_BASE_URL');
  Future<bool> Function()? onTokenExpired;

  ApiService()
    : _dio = Dio(
        BaseOptions(
          baseUrl: _baseUrl,
          connectTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 15),
          headers: const {
            'Accept': 'application/json',
          },
        ),
      ) {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onError: (DioException error, ErrorInterceptorHandler handler) async {
          if (error.response?.statusCode == 401) {
            final path = error.requestOptions.path;
            if (!path.endsWith('/login') &&
                error.requestOptions.data is! FormData &&
                onTokenExpired != null) {
              final refreshed = await onTokenExpired!();
              if (refreshed) {
                final opts = error.requestOptions;
                opts.headers['Authorization'] =
                    _dio.options.headers['Authorization'];
                try {
                  final response = await _dio.fetch(opts);
                  return handler.resolve(response);
                } catch (retryError) {
                  if (retryError is DioException) {
                    return handler.next(retryError);
                  }
                }
              }
            }
          }
          return handler.next(error);
        },
      ),
    );
  }

  static String get _baseUrl {
    if (_configuredBaseUrl.isNotEmpty) {
      return _normalizeBaseUrl(_configuredBaseUrl);
    }
    if (kIsWeb) return 'http://127.0.0.1:8000/api';
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000/api';
    }
    return 'http://127.0.0.1:8000/api';
  }

  static String _normalizeBaseUrl(String baseUrl) {
    final normalized = baseUrl.trim().replaceFirst(RegExp(r'/+$'), '');
    if (normalized.isEmpty) {
      throw ArgumentError.value(baseUrl, 'baseUrl', 'Must not be empty.');
    }
    return normalized.endsWith('/api') ? normalized : '$normalized/api';
  }

  final Dio _dio;
  Map<String, Map<String, dynamic>> _lastAttendanceLeaveDays = const {};
  Map<String, dynamic>? _lastLeaveBalance;

  Map<String, Map<String, dynamic>> get lastAttendanceLeaveDays =>
      _lastAttendanceLeaveDays;

  Map<String, dynamic>? get lastLeaveBalance => _lastLeaveBalance;

  String get baseUrl => _dio.options.baseUrl;

  String get avatarImageUrl => '$baseUrl/profile/avatar';

  String userAvatarImageUrl(dynamic userId) => '$baseUrl/users/$userId/avatar';

  String? avatarEndpointForUser(Map<String, dynamic> user) {
    final rawAvatar = user['avatar']?.toString().trim();
    final rawUrl = user['avatar_url']?.toString().trim();
    final avatarVersion = (rawAvatar != null && rawAvatar.isNotEmpty)
        ? rawAvatar
        : (rawUrl != null && rawUrl.isNotEmpty ? rawUrl : null);
    if (avatarVersion == null) return null;

    final userId = user['id']?.toString().trim();
    final endpoint = (userId != null && userId.isNotEmpty)
        ? userAvatarImageUrl(userId)
        : avatarImageUrl;

    return Uri.parse(endpoint)
        .replace(queryParameters: {'v': avatarVersion})
        .toString();
  }

  Map<String, String> get authorizationHeaders {
    final authorization = _dio.options.headers['Authorization']?.toString();
    return authorization == null
        ? const <String, String>{}
        : {'Authorization': authorization};
  }

  void setBaseUrl(String baseUrl) {
    _dio.options.baseUrl = _normalizeBaseUrl(baseUrl);
  }

  void setToken(String? token) {
    if (token == null || token.isEmpty) {
      _dio.options.headers.remove('Authorization');
    } else {
      _dio.options.headers['Authorization'] = 'Bearer $token';
    }
  }

  Future<Map<String, dynamic>> login(String username, String password) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/login',
      data: {'username': username, 'password': password},
    );
    return response.data ?? <String, dynamic>{};
  }

  Future<void> logout() async {
    await _dio.post<void>('/logout');
  }

  Future<Map<String, dynamic>> profile() async {
    final response = await _dio.get<Map<String, dynamic>>('/profile');
    return _mapData(response.data);
  }

  Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> data) async {
    final response = await _dio.put<Map<String, dynamic>>(
      '/profile',
      data: data,
    );
    return _mapData(response.data);
  }

  Future<Map<String, dynamic>> uploadAvatar(
    String filePath, {
    List<int>? bytes,
    String? fileName,
  }) async {
    var resolvedFileName = fileName ?? filePath.split(RegExp(r'[\\/]')).last;
    if (resolvedFileName.isEmpty || !resolvedFileName.contains('.')) {
      resolvedFileName = 'avatar_${DateTime.now().millisecondsSinceEpoch}.jpg';
    }

    final ext = resolvedFileName.split('.').last.toLowerCase();
    MediaType mediaType;
    if (ext == 'png') {
      mediaType = MediaType('image', 'png');
    } else if (ext == 'webp') {
      mediaType = MediaType('image', 'webp');
    } else {
      mediaType = MediaType('image', 'jpeg');
    }

    final MultipartFile file;
    if (bytes != null && bytes.isNotEmpty) {
      file = MultipartFile.fromBytes(
        bytes,
        filename: resolvedFileName,
        contentType: mediaType,
      );
    } else {
      file = await MultipartFile.fromFile(
        filePath,
        filename: resolvedFileName,
        contentType: mediaType,
      );
    }

    final formData = FormData.fromMap({
      'avatar': file,
    });

    final response = await _dio.post<Map<String, dynamic>>(
      '/profile/avatar',
      data: formData,
    );
    final map = _mapData(response.data);
    if (response.data?['avatar_url'] != null) {
      map['avatar_url'] = response.data!['avatar_url'];
    }
    return map;
  }

  String? resolveStorageUrl(String? urlOrPath) {
    if (urlOrPath == null || urlOrPath.trim().isEmpty) return null;
    final clean = urlOrPath.trim();
    if (clean.startsWith('http://') || clean.startsWith('https://')) {
      final uri = Uri.tryParse(clean);
      final apiUri = Uri.tryParse(_dio.options.baseUrl);
      if (uri != null && apiUri != null) {
        if ((uri.host == 'localhost' || uri.host == '127.0.0.1') &&
            apiUri.host != uri.host) {
          return uri.replace(host: apiUri.host, port: apiUri.port).toString();
        }
      }
      return clean;
    }
    final cleanPath = clean.startsWith('/') ? clean.substring(1) : clean;
    final baseWithoutApi =
        _dio.options.baseUrl.replaceFirst(RegExp(r'/api/?$'), '');
    return '$baseWithoutApi/storage/$cleanPath';
  }

  String? requestAttachmentUrl(Map<String, dynamic> item) {
    final id = item['id']?.toString().trim();
    if (id != null && id.isNotEmpty) {
      return '${_dio.options.baseUrl}/requests/$id/attachment';
    }
    return resolveStorageUrl(
      item['attachment_url']?.toString() ?? item['attachment']?.toString(),
    );
  }

  Future<Uint8List> downloadBytes(String url) async {
    final response = await _dio.get<List<int>>(
      url,
      options: Options(responseType: ResponseType.bytes),
    );
    final data = response.data;
    if (data == null || data.isEmpty) {
      throw StateError('Berkas kosong atau gagal diunduh.');
    }
    return Uint8List.fromList(data);
  }

  Future<List<Map<String, dynamic>>> attendance(String month) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/attendance',
      queryParameters: {'month': month},
    );
    final rawLeaveDays = response.data?['leave_days'];
    if (rawLeaveDays is Map) {
      final parsed = <String, Map<String, dynamic>>{};
      rawLeaveDays.forEach((key, value) {
        if (value is Map) {
          parsed[key.toString()] = Map<String, dynamic>.from(value);
        }
      });
      _lastAttendanceLeaveDays = parsed;
    } else {
      _lastAttendanceLeaveDays = const {};
    }
    return _mapList(response.data);
  }

  Future<Map<String, dynamic>> hrdDashboard({
    String? month,
    String? date,
  }) async {
    final queryParameters = <String, String>{};
    if (month != null) queryParameters['month'] = month;
    if (date != null) queryParameters['date'] = date;

    final response = await _dio.get<Map<String, dynamic>>(
      '/hrd/dashboard',
      queryParameters: queryParameters,
    );
    return _mapData(response.data);
  }

  Future<Map<String, dynamic>> detectAttendanceFace({
    required List<int> photoBytes,
    String? photoFileName,
  }) async {
    final data = FormData.fromMap({
      'foto': MultipartFile.fromBytes(
        photoBytes,
        filename: photoFileName == null || photoFileName.trim().isEmpty
            ? 'frame_${DateTime.now().millisecondsSinceEpoch}.jpg'
            : photoFileName,
        contentType: MediaType('image', 'jpeg'),
      ),
    });
    final response = await _dio.post<Map<String, dynamic>>(
      '/attendance/face-detect',
      data: data,
    );
    final body = response.data ?? const <String, dynamic>{};
    return {
      'aligned': body['aligned'] == true,
      'reason': body['reason']?.toString() ?? '',
      'message': body['message']?.toString() ?? '',
    };
  }

  Future<Map<String, dynamic>> recordAttendance(
    String action, {
    List<int>? photoBytes,
    String? photoFileName,
  }) async {
    final data = photoBytes == null
        ? null
        : FormData.fromMap({
            'foto': MultipartFile.fromBytes(
              photoBytes,
              filename: photoFileName == null || photoFileName.trim().isEmpty
                  ? 'attendance_${DateTime.now().millisecondsSinceEpoch}.jpg'
                  : photoFileName,
              contentType: photoFileName?.toLowerCase().endsWith('.png') == true
                  ? MediaType('image', 'png')
                  : MediaType('image', 'jpeg'),
            ),
          });
    final response = await _dio.post<Map<String, dynamic>>(
      '/attendance/$action',
      data: data,
    );
    final result = _mapData(response.data);
    if (response.data?['message'] != null && result['message'] == null) {
      result['message'] = response.data!['message'];
    }
    if (response.data?['face_verified'] != null) {
      result['face_verified'] = response.data!['face_verified'];
    }
    if (response.data?['similarity'] != null) {
      result['similarity'] = response.data!['similarity'];
    }
    return result;
  }

  Future<Map<String, dynamic>> faceStatus() async {
    final response = await _dio.get<Map<String, dynamic>>('/face/status');
    return _mapData(response.data);
  }

  Future<Map<String, dynamic>> enrollFace(
    List<int> photoBytes, {
    String? fileName,
    String pose = 'front',
  }) async {
    final resolvedName = fileName == null || fileName.trim().isEmpty
        ? 'face_${DateTime.now().millisecondsSinceEpoch}.jpg'
        : fileName;
    final mediaType = resolvedName.toLowerCase().endsWith('.png')
        ? MediaType('image', 'png')
        : MediaType('image', 'jpeg');

    final formData = FormData.fromMap({
      'pose': pose,
      'file': MultipartFile.fromBytes(
        photoBytes,
        filename: resolvedName,
        contentType: mediaType,
      ),
    });

    final response = await _dio.post<Map<String, dynamic>>(
      '/face/enroll',
      data: formData,
    );
    final result = _mapData(response.data);
    if (response.data?['message'] != null && result['message'] == null) {
      result['message'] = response.data!['message'];
    }
    return result;
  }

  Future<void> removeFaceEnrollment() async {
    await _dio.delete<Map<String, dynamic>>('/face/enroll');
  }

  Future<List<Map<String, dynamic>>> requests() async {
    final response = await _dio.get<Map<String, dynamic>>('/requests');
    final balance = response.data?['leave_balance'];
    _lastLeaveBalance =
        balance is Map ? Map<String, dynamic>.from(balance) : null;
    return _mapList(response.data);
  }

  Future<Map<String, dynamic>> submitRequest(
    Map<String, dynamic> data, {
    String? attachmentPath,
    List<int>? attachmentBytes,
    String? attachmentFileName,
  }) async {
    dynamic payload;
    final hasBytes = attachmentBytes != null && attachmentBytes.isNotEmpty;
    final hasPath = attachmentPath != null && attachmentPath.isNotEmpty;

    if (hasBytes || hasPath) {
      final map = Map<String, dynamic>.from(data);
      final fileName = attachmentFileName ??
          (hasPath
              ? attachmentPath.split(RegExp(r'[\\/]')).last
              : 'surat_lampiran.pdf');

      if (hasBytes) {
        map['attachment'] = MultipartFile.fromBytes(
          attachmentBytes,
          filename: fileName,
        );
      } else if (hasPath) {
        map['attachment'] = await MultipartFile.fromFile(
          attachmentPath,
          filename: fileName,
        );
      }
      payload = FormData.fromMap(map);
    } else {
      payload = data;
    }

    final response = await _dio.post<Map<String, dynamic>>(
      '/requests',
      data: payload,
    );
    return _mapData(response.data);
  }

  Future<Map<String, dynamic>> decideRequest(
    String requestId,
    Map<String, dynamic> data,
  ) async {
    final response = await _dio.patch<Map<String, dynamic>>(
      '/requests/$requestId/decision',
      data: data,
    );
    return _mapData(response.data);
  }

  static Map<String, dynamic> _mapData(Map<String, dynamic>? response) {
    final data = response?['data'];
    return data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{};
  }

  static List<Map<String, dynamic>> _mapList(Map<String, dynamic>? response) {
    final data = response?['data'];
    if (data is! List) return const [];
    return data.map((item) => Map<String, dynamic>.from(item as Map)).toList();
  }

  static String errorMessage(Object error) {
    if (error is DioException) {
      final response = error.response?.data;
      if (response is Map) {
        if (response['message'] is String &&
            (response['message'] as String).isNotEmpty) {
          return response['message'] as String;
        }
        if (response['errors'] is Map) {
          final errors = response['errors'] as Map;
          if (errors.isNotEmpty) {
            final firstError = errors.values.first;
            if (firstError is List && firstError.isNotEmpty) {
              return firstError.first.toString();
            }
            if (firstError is String) {
              return firstError;
            }
          }
        }
      }
      if (error.response == null) {
        return 'Tidak dapat terhubung ke server. Pastikan Laravel aktif di port 8000.';
      }
      if (error.message?.isNotEmpty ?? false) {
        return error.message!;
      }
    }
    final str = error.toString();
    if (str.startsWith('Exception: ')) {
      return str.substring(11);
    }
    return str;
  }
}
