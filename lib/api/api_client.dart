import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:get/get_connect/http/src/request/request.dart';
import 'package:tayer/api/api_checker.dart';
import 'package:tayer/features/address/domain/models/address_model.dart';
import 'package:tayer/common/models/error_response.dart';
import 'package:tayer/common/models/module_model.dart';
import 'package:tayer/util/app_constants.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;

class ApiClient extends GetxService {
  final String appBaseUrl;
  final SharedPreferences sharedPreferences;
  static final String noInternetMessage = 'connection_to_api_server_failed'.tr;
  final int timeoutInSeconds = 12;

  String? token;
  late Map<String, String> _mainHeaders;
  final http.Client _httpClient = http.Client();
  Future<void> _backgroundRefresh = Future<void>.value();
  int? _snapshotPrimedAt;

  static const String _cachePrefix = 'herogo_http_cache_v1_';
  static const int _maximumCachedBodyBytes = 750000;

  ApiClient({required this.appBaseUrl, required this.sharedPreferences}) {
    token = sharedPreferences.getString(AppConstants.token);
    AddressModel? addressModel;
    try {
      addressModel = AddressModel.fromJson(
        jsonDecode(sharedPreferences.getString(AppConstants.userAddress)!),
      );
    } catch (_) {}
    int? moduleID;
    if (GetPlatform.isWeb &&
        sharedPreferences.containsKey(AppConstants.moduleId)) {
      try {
        moduleID = ModuleModel.fromJson(
          jsonDecode(sharedPreferences.getString(AppConstants.moduleId)!),
        ).id;
      } catch (_) {}
    }
    updateHeader(
      token,
      addressModel?.zoneIds,
      addressModel?.areaIds,
      sharedPreferences.getString(AppConstants.languageCode),
      moduleID,
      addressModel?.latitude,
      addressModel?.longitude,
    );
  }

  Map<String, String> updateHeader(
    String? token,
    List<int>? zoneIDs,
    List<int>? operationIds,
    String? languageCode,
    int? moduleID,
    String? latitude,
    String? longitude, {
    bool setHeader = true,
  }) {
    Map<String, String> header = {};

    if (moduleID != null ||
        sharedPreferences.getString(AppConstants.cacheModuleId) != null) {
      header.addAll({
        AppConstants.moduleId:
            '${moduleID ?? ModuleModel.fromJson(jsonDecode(sharedPreferences.getString(AppConstants.cacheModuleId)!)).id}',
      });
    }
    header.addAll({
      'Content-Type': 'application/json; charset=UTF-8',
      AppConstants.zoneId: zoneIDs != null ? jsonEncode(zoneIDs) : '',

      ///this will add in ride module
      // AppConstants.operationAreaId: operationIds != null ? jsonEncode(operationIds) : '',
      AppConstants.localizationKey:
          languageCode ?? AppConstants.languages[0].languageCode!,
      AppConstants.latitude: latitude != null ? jsonEncode(latitude) : '',
      AppConstants.longitude: longitude != null ? jsonEncode(longitude) : '',
    });
    if (token != null && token.trim().isNotEmpty) {
      header['Authorization'] = 'Bearer ${token.trim()}';
    }
    if (setHeader) {
      _mainHeaders = header;
    }
    return header;
  }

  /// Returns whether an unauthorized response belongs to the token that is
  /// still active now. Requests started before a login/logout can finish late;
  /// such a stale 401 must never destroy the newer session.
  bool isUnauthorizedForCurrentSession(Response response) {
    final String? activeToken = token?.trim();
    String? authorization;
    for (final MapEntry<String, String> header
        in response.request?.headers.entries ??
            const <MapEntry<String, String>>[]) {
      if (header.key.toLowerCase() == 'authorization') {
        authorization = header.value;
        break;
      }
    }
    if (activeToken == null || activeToken.isEmpty || authorization == null) {
      return false;
    }
    return authorization.trim() == 'Bearer $activeToken';
  }

  Future<Response> getData(
    String uri, {
    Map<String, dynamic>? query,
    Map<String, String>? headers,
    bool handleError = true,
    int? timeout,
    bool forceRefresh = false,
  }) async {
    final Map<String, String> effectiveHeaders = headers ?? _mainHeaders;
    final bool cacheable = _isCacheableGet(uri);

    if (cacheable && !forceRefresh) {
      final Response? cached = _readCachedResponse(
        uri,
        effectiveHeaders,
        maxAge: _freshnessFor(uri),
      );
      if (cached != null) {
        _queueRefresh(uri, effectiveHeaders, timeout);
        return cached;
      }
    }

    try {
      if (kDebugMode) {
        debugPrint('====> GET $uri');
      }
      http.Response response = await _httpClient
          .get(Uri.parse(appBaseUrl + uri), headers: effectiveHeaders)
          .timeout(Duration(seconds: timeout ?? timeoutInSeconds));
      if (cacheable && response.statusCode == 200) {
        await _writeCachedResponse(uri, effectiveHeaders, response.body);
      }
      return handleResponse(response, uri, handleError);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('GET $uri failed: $e');
      }
      if (cacheable) {
        final Response? stale = _readCachedResponse(
          uri,
          effectiveHeaders,
          maxAge: const Duration(days: 2),
          stale: true,
        );
        if (stale != null) {
          return stale;
        }
      }
      return Response(statusCode: 1, statusText: noInternetMessage);
    }
  }

  /// Warms the exact endpoint caches consumed by the existing controllers.
  /// Old servers remain supported: returning false simply makes the caller use
  /// the individual endpoints as it did before this optimization.
  Future<bool> preloadHomeSnapshot() {
    return _preloadSnapshot(
      '/api/v1/home/snapshot',
      requiredUris: const [
        AppConstants.bannerUri,
        AppConstants.categoryUri,
        '${AppConstants.discountedItemsUri}?type=all&offset=1&limit=50',
        '${AppConstants.popularStoreUri}?type=all',
      ],
    );
  }

  Future<bool> preloadStoreSnapshot(int storeId) {
    return _preloadSnapshot(
      '/api/v1/stores/$storeId/snapshot',
      requiredUris: [
        '${AppConstants.storeDetailsUri}$storeId',
        AppConstants.categoryUri,
        '${AppConstants.storeItemUri}?store_id=$storeId&category_id=0&offset=1&limit=13&type=all',
      ],
    );
  }

  Future<bool> _preloadSnapshot(
    String snapshotUri, {
    required List<String> requiredUris,
  }) async {
    final bool alreadyWarm = requiredUris.every(
      (String uri) =>
          _readCachedResponse(uri, _mainHeaders, maxAge: _freshnessFor(uri)) !=
          null,
    );

    if (alreadyWarm) {
      _snapshotPrimedAt = DateTime.now().millisecondsSinceEpoch;
      _queueSnapshotRefresh(snapshotUri);
      return true;
    }

    return _fetchSnapshot(snapshotUri);
  }

  void _queueSnapshotRefresh(String snapshotUri) {
    _backgroundRefresh = _backgroundRefresh.catchError((Object _) {}).then((
      _,
    ) async {
      await _fetchSnapshot(snapshotUri);
    });
  }

  Future<bool> _fetchSnapshot(String snapshotUri) async {
    try {
      final http.Response raw = await _httpClient
          .get(Uri.parse(appBaseUrl + snapshotUri), headers: _mainHeaders)
          .timeout(const Duration(seconds: 8));
      if (raw.statusCode != 200) {
        return false;
      }

      final dynamic decoded = jsonDecode(raw.body);
      final dynamic responses = decoded is Map ? decoded['responses'] : null;
      if (responses is! Map) {
        return false;
      }

      for (final MapEntry<dynamic, dynamic> entry in responses.entries) {
        if (entry.key is String && entry.value != null) {
          await _writeCachedResponse(
            entry.key as String,
            _mainHeaders,
            jsonEncode(entry.value),
          );
        }
      }
      _snapshotPrimedAt = DateTime.now().millisecondsSinceEpoch;
      return true;
    } catch (error) {
      if (kDebugMode) {
        debugPrint('Snapshot $snapshotUri failed: $error');
      }
      return false;
    }
  }

  void _queueRefresh(String uri, Map<String, String> headers, int? timeout) {
    if (_snapshotPrimedAt != null &&
        DateTime.now().millisecondsSinceEpoch - _snapshotPrimedAt! < 30000) {
      return;
    }
    final Map<String, String> capturedHeaders = Map<String, String>.from(
      headers,
    );
    _backgroundRefresh = _backgroundRefresh.catchError((Object _) {}).then((
      _,
    ) async {
      try {
        final http.Response response = await _httpClient
            .get(Uri.parse(appBaseUrl + uri), headers: capturedHeaders)
            .timeout(Duration(seconds: timeout ?? timeoutInSeconds));
        if (response.statusCode == 200) {
          await _writeCachedResponse(uri, capturedHeaders, response.body);
        }
      } catch (_) {
        // Stale data is intentionally kept when a background refresh fails.
      }
    });
  }

  bool _isCacheableGet(String uri) {
    const List<String> prefixes = [
      '/api/v1/config',
      '/api/v1/module',
      '/api/v1/banners',
      '/api/v1/other-banners',
      '/api/v1/categories',
      '/api/v1/items',
      '/api/v1/stores',
      '/api/v1/campaigns',
      '/api/v1/advertisement',
      '/api/v1/parcel-category',
      '/api/v1/flash-sales',
      '/api/v1/common-condition',
      '/api/v1/brand',
    ];

    if (uri.contains('/search') ||
        uri.contains('place-api') ||
        uri.contains('distance-api') ||
        uri.contains('direction-api') ||
        uri.contains('get-zone-id')) {
      return false;
    }
    return prefixes.any(uri.startsWith);
  }

  Duration _freshnessFor(String uri) {
    if (uri == AppConstants.configUri || uri == '${AppConstants.configUri}/') {
      return const Duration(hours: 6);
    }
    if (uri.startsWith(AppConstants.moduleUri)) {
      return const Duration(minutes: 30);
    }
    if (uri.startsWith(AppConstants.storeDetailsUri)) {
      return const Duration(minutes: 5);
    }
    return const Duration(minutes: 10);
  }

  Future<void> _writeCachedResponse(
    String uri,
    Map<String, String> headers,
    String body,
  ) async {
    if (utf8.encode(body).length > _maximumCachedBodyBytes) {
      return;
    }
    final String value = jsonEncode({
      'saved_at': DateTime.now().millisecondsSinceEpoch,
      'body': body,
    });
    await sharedPreferences.setString(_cacheKey(uri, headers), value);
  }

  Response? _readCachedResponse(
    String uri,
    Map<String, String> headers, {
    required Duration maxAge,
    bool stale = false,
  }) {
    try {
      final String? raw = sharedPreferences.getString(_cacheKey(uri, headers));
      if (raw == null) return null;
      final Map<String, dynamic> cached = Map<String, dynamic>.from(
        jsonDecode(raw),
      );
      final int savedAt = cached['saved_at'] as int;
      if (DateTime.now().millisecondsSinceEpoch - savedAt >
          maxAge.inMilliseconds) {
        return null;
      }
      final String bodyString = cached['body'] as String;
      dynamic body;
      try {
        body = jsonDecode(bodyString);
      } catch (_) {
        body = bodyString;
      }
      return Response(
        statusCode: 200,
        body: body,
        bodyString: bodyString,
        headers: {'x-herogo-client-cache': stale ? 'STALE' : 'HIT'},
      );
    } catch (_) {
      return null;
    }
  }

  String _cacheKey(String uri, Map<String, String> headers) {
    final bool globalConfig =
        uri == AppConstants.configUri || uri == '${AppConstants.configUri}/';
    final String identity = [
      uri,
      globalConfig ? '' : headers[AppConstants.zoneId] ?? '',
      globalConfig ? '' : headers[AppConstants.moduleId] ?? '',
      headers[AppConstants.localizationKey] ?? '',
      globalConfig ? '' : _normalizedCoordinate(headers[AppConstants.latitude]),
      globalConfig
          ? ''
          : _normalizedCoordinate(headers[AppConstants.longitude]),
    ].join('|');
    int hash = 0x811c9dc5;
    for (final int unit in identity.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xffffffff;
    }
    return '$_cachePrefix${hash.toRadixString(16).padLeft(8, '0')}';
  }

  String _normalizedCoordinate(String? value) {
    if (value == null || value.isEmpty) return '';
    final double? coordinate = double.tryParse(value.replaceAll('"', ''));
    return coordinate?.toStringAsFixed(3) ?? value;
  }

  Future<Response> postData(
    String uri,
    dynamic body, {
    Map<String, String>? headers,
    int? timeout,
    bool handleError = true,
  }) async {
    try {
      if (kDebugMode) {
        debugPrint('====> POST $uri');
      }
      http.Response response = await _httpClient
          .post(
            Uri.parse(appBaseUrl + uri),
            body: jsonEncode(body),
            headers: headers ?? _mainHeaders,
          )
          .timeout(Duration(seconds: timeout ?? timeoutInSeconds));
      return handleResponse(response, uri, handleError);
    } catch (e) {
      return Response(statusCode: 1, statusText: noInternetMessage);
    }
  }

  Future<Response> postMultipartData(
    String uri,
    Map<String, String> body,
    List<MultipartBody> multipartBody, {
    Map<String, String>? headers,
    bool handleError = true,
  }) async {
    try {
      if (kDebugMode) {
        debugPrint('====> MULTIPART POST $uri (${multipartBody.length} files)');
      }
      http.MultipartRequest request = http.MultipartRequest(
        'POST',
        Uri.parse(appBaseUrl + uri),
      );
      request.headers.addAll(headers ?? _mainHeaders);
      for (MultipartBody multipart in multipartBody) {
        if (multipart.file != null) {
          Uint8List list = await multipart.file!.readAsBytes();
          request.files.add(
            http.MultipartFile(
              multipart.key,
              multipart.file!.readAsBytes().asStream(),
              list.length,
              filename: '${DateTime.now().toString()}.png',
            ),
          );
        }
      }
      request.fields.addAll(body);
      http.Response response = await http.Response.fromStream(
        await _httpClient.send(request),
      );
      return handleResponse(response, uri, handleError);
    } catch (e) {
      return Response(statusCode: 1, statusText: noInternetMessage);
    }
  }

  Future<Response> putData(
    String uri,
    dynamic body, {
    Map<String, String>? headers,
    bool handleError = true,
  }) async {
    try {
      if (kDebugMode) {
        debugPrint('====> PUT $uri');
      }
      http.Response response = await _httpClient
          .put(
            Uri.parse(appBaseUrl + uri),
            body: jsonEncode(body),
            headers: headers ?? _mainHeaders,
          )
          .timeout(Duration(seconds: timeoutInSeconds));
      return handleResponse(response, uri, handleError);
    } catch (e) {
      return Response(statusCode: 1, statusText: noInternetMessage);
    }
  }

  Future<Response> deleteData(
    String uri, {
    Map<String, String>? headers,
    bool handleError = true,
  }) async {
    try {
      if (kDebugMode) {
        debugPrint('====> DELETE $uri');
      }
      http.Response response = await _httpClient
          .delete(Uri.parse(appBaseUrl + uri), headers: headers ?? _mainHeaders)
          .timeout(Duration(seconds: timeoutInSeconds));
      return handleResponse(response, uri, handleError);
    } catch (e) {
      return Response(statusCode: 1, statusText: noInternetMessage);
    }
  }

  Response handleResponse(
    http.Response response,
    String uri,
    bool handleError,
  ) {
    dynamic body;
    try {
      body = jsonDecode(response.body);
    } catch (_) {}
    Response response0 = Response(
      body: body ?? response.body,
      bodyString: response.body.toString(),
      request: Request(
        headers: response.request!.headers,
        method: response.request!.method,
        url: response.request!.url,
      ),
      headers: response.headers,
      statusCode: response.statusCode,
      statusText: response.reasonPhrase,
    );
    if (response0.statusCode != 200 &&
        response0.body != null &&
        response0.body is! String) {
      if (response0.body.toString().startsWith('{errors: [{code:')) {
        ErrorResponse errorResponse = ErrorResponse.fromJson(response0.body);
        response0 = Response(
          statusCode: response0.statusCode,
          body: response0.body,
          bodyString: response0.bodyString,
          request: response0.request,
          headers: response0.headers,
          statusText: errorResponse.errors![0].message,
        );
      } else if (response0.body.toString().startsWith('{message')) {
        response0 = Response(
          statusCode: response0.statusCode,
          body: response0.body,
          bodyString: response0.bodyString,
          request: response0.request,
          headers: response0.headers,
          statusText: response0.body['message'],
        );
      }
    } else if (response0.statusCode != 200 && response0.body == null) {
      response0 = Response(statusCode: 0, statusText: noInternetMessage);
    }
    if (kDebugMode) {
      debugPrint('====> API Response: [${response0.statusCode}] $uri');
    }
    if (handleError) {
      if (response0.statusCode == 200) {
        return response0;
      } else {
        ApiChecker.checkApi(response0);
        // Preserve the real status and error body. Returning an empty response
        // made controllers keep nullable lists in an endless loading state.
        return response0;
      }
    } else {
      return response0;
    }
  }

  @override
  void onClose() {
    _httpClient.close();
    super.onClose();
  }
}

class MultipartBody {
  String key;
  XFile? file;

  MultipartBody(this.key, this.file);
}
