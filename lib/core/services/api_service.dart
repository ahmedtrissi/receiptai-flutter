import 'dart:convert';
import 'package:dio/dio.dart';
import '../constants/api_constants.dart';
import 'auth_service.dart';

class ApiService {
  static final Dio _dio = Dio(
    BaseOptions(
      baseUrl: ApiConstants.baseUrl,
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 60),
      responseType: ResponseType.json,
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
    ),
  )..interceptors.add(
    InterceptorsWrapper(
      onResponse: (response, handler) {
        if (response.data is String) {
          try { response.data = jsonDecode(response.data as String); } catch (_) {}
        }
        handler.next(response);
      },
      onError: (error, handler) {
        if (error.response?.data is String) {
          try { error.response!.data = jsonDecode(error.response!.data as String); } catch (_) {}
        }
        handler.next(error);
      },
    ),
  );

  static Future<void> _addAuthHeader() async {
    final token = await AuthService.getToken();
    if (token != null) {
      _dio.options.headers['Authorization'] = 'Bearer $token';
    } else {
      _dio.options.headers.remove('Authorization');
    }
  }

  static Future<Response> get(String path) async {
    await _addAuthHeader();
    return await _dio.get(path);
  }

  static Future<Response> post(String path, {Map<String, dynamic>? data}) async {
    await _addAuthHeader();
    return await _dio.post(path, data: data);
  }

  static Future<Response> put(String path, {Map<String, dynamic>? data}) async {
    await _addAuthHeader();
    return await _dio.put(path, data: data);
  }

  static Future<Response> delete(String path) async {
    await _addAuthHeader();
    return await _dio.delete(path);
  }
  static Future<Response> postFormData(String path,
    {required FormData formData}) async {
  await _addAuthHeader();
  return await _dio.post(
    path,
    data: formData,
    options: Options(contentType: 'multipart/form-data'),
  );
}
}