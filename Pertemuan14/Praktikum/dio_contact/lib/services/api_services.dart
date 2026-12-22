import 'package:dio/dio.dart';
import 'package:dio_contact/model/contact_model.dart';
import 'package:dio_contact/model/login_model.dart';
import 'package:dio_contact/services/auth_manager.dart';
import 'package:flutter/material.dart';

class ApiServices {
  final Dio dio = Dio(
    BaseOptions(
      baseUrl: 'https://contactsapi-production.up.railway.app',
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      headers: {'Content-Type': 'application/json'},
    ),
  );

  ApiServices() {
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await AuthManager.getToken();
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (e, handler) async {
          if (e.response?.statusCode == 401 &&
              e.requestOptions.path != '/login') {
            await AuthManager.logout();
          }
          handler.next(e);
        },
      ),
    );
  }

  Future<List<ContactsModel>?> getAllContact() async {
    try {
      final response = await dio.get('/v2/contacts');

      if (response.statusCode == 200) {
        final list = (response.data['data'] as List? ?? [])
            .map((e) => ContactsModel.fromJson(e))
            .toList();
        return list;
      }
      return null;
    } on DioException catch (e) {
      debugPrint('Dio error : ${e.response?.statusCode} - ${e.message}');
      return null;
    }
  }

  Future<ContactsModel?> getSingleContact(String id) async {
    try {
      final response = await dio.get('/v2/contacts/$id');

      if (response.statusCode == 200) {
        return ContactsModel.fromJson(response.data);
      }
      return null;
    } on DioException catch (e) {
      debugPrint('Dio error: ${e.response?.statusCode} - ${e.message}');
      return null;
    }
  }

  Future<ContactResponse?> postContact(ContactInput ct) async {
    try {
      final response = await dio.post('/v2/insert', data: ct.toJson());

      if (response.statusCode == 201) {
        return ContactResponse.fromJson(response.data);
      }
      return null;
    } on DioException catch (e) {
      debugPrint('Dio error: ${e.response?.statusCode} - ${e.message}');
      return null;
    }
  }

  Future<ContactResponse?> putContact(String id, ContactInput ct) async {
    try {
      final response = await dio.put('/v2/update/$id', data: ct.toJson());

      if (response.statusCode == 200) {
        return ContactResponse.fromJson(response.data);
      }
      return null;
    } on DioException catch (e) {
      debugPrint('Dio error: ${e.response?.statusCode} - ${e.message}');
      return null;
    }
  }

  Future<ContactResponse?> deleteContact(String id) async {
    try {
      final response = await dio.delete('/v2/delete/$id');

      if (response.statusCode == 200) {
        return ContactResponse.fromJson(response.data);
      }
      return null;
    } on DioException catch (e) {
      debugPrint('Dio error: ${e.response?.statusCode} - ${e.message}');
      return null;
    }
  }

  Future<LoginResponse?> login(LoginInput login) async {
    try {
      final response = await dio.post(
        '/login',
        data: login.toJson(),
      );
      if (response.statusCode == 200) {
        return LoginResponse.fromJson(response.data);
      }
      return null;
    } on DioException catch (e) {
      if (e.response?.data is Map<String, dynamic>) {
        return LoginResponse.fromJson(e.response!.data);
      }
      debugPrint('Login error: ${e.message}');
      return null;
    }
  }
}
