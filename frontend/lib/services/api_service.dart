import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class UnauthorizedException implements Exception {
  final String message;
  UnauthorizedException([this.message = 'Session expired. Please sign in again.']);

  @override
  String toString() => message;
}

class ApiService {
  static const String baseUrl = 'http://localhost:8080/api';

  static VoidCallback? onUnauthorized;

  static Future<Map<String, String>> _headers({bool auth = true}) async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (auth) {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }
    return headers;
  }

  static dynamic _processResponse(http.Response res, {bool auth = true}) {
    dynamic data;
    if (res.body.isNotEmpty) {
      try {
        data = jsonDecode(res.body);
      } catch (_) {
        data = {'message': res.body};
      }
    } else {
      data = <String, dynamic>{};
    }

    if (res.statusCode >= 200 && res.statusCode < 300) {
      return data;
    }

    if (auth && (res.statusCode == 401 || res.statusCode == 403)) {
      onUnauthorized?.call();
      throw UnauthorizedException(
        (data is Map && data['message'] != null)
            ? data['message'].toString()
            : 'Authentication expired or access denied (${res.statusCode}).',
      );
    }

    final errorMessage = (data is Map && data['message'] != null)
        ? data['message'].toString()
        : 'Request failed with status ${res.statusCode}';
    throw Exception(errorMessage);
  }

  static Future<dynamic> get(String path, {bool auth = true}) async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl$path'), headers: await _headers(auth: auth))
          .timeout(const Duration(seconds: 20));
      return _processResponse(res, auth: auth);
    } on TimeoutException {
      throw Exception('Connection timed out. Please verify the Spring Boot server is running.');
    }
  }

  static Future<dynamic> post(String path, Map<String, dynamic> body, {bool auth = true}) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl$path'),
            headers: await _headers(auth: auth),
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 20));
      return _processResponse(res, auth: auth);
    } on TimeoutException {
      throw Exception('Connection timed out. Please verify the Spring Boot server is running.');
    }
  }

  static Future<dynamic> put(String path, [Map<String, dynamic>? body]) async {
    try {
      final res = await http
          .put(
            Uri.parse('$baseUrl$path'),
            headers: await _headers(auth: true),
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(const Duration(seconds: 20));
      return _processResponse(res, auth: true);
    } on TimeoutException {
      throw Exception('Connection timed out. Please verify the Spring Boot server is running.');
    }
  }

  static Future<dynamic> delete(String path) async {
    try {
      final res = await http
          .delete(Uri.parse('$baseUrl$path'), headers: await _headers(auth: true))
          .timeout(const Duration(seconds: 20));
      return _processResponse(res, auth: true);
    } on TimeoutException {
      throw Exception('Connection timed out. Please verify the Spring Boot server is running.');
    }
  }

  static Future<dynamic> approveCompany(int companyId) =>
      put('/super-admin/companies/$companyId/approve');

  static Future<dynamic> rejectCompany(int companyId) =>
      put('/super-admin/companies/$companyId/reject');

  static Future<dynamic> removeCompany(int companyId) =>
      put('/super-admin/companies/$companyId/remove');

  /// Get user notifications
  static Future<dynamic> getUserNotifications(int userId) =>
      get('/notifications/user/$userId');

  /// Get unread notification count for user
  static Future<dynamic> getUnreadCount(int userId) =>
      get('/notifications/user/$userId/unread-count');

  /// Mark a notification as read
  static Future<dynamic> markAsRead(int notificationId) =>
      put('/notifications/$notificationId/read');

  /// Mark all notifications as read for user
  static Future<dynamic> markAllAsRead(int userId) =>
      put('/notifications/user/$userId/read-all');

  /// Delete a notification
  static Future<dynamic> deleteNotification(int notificationId) =>
      delete('/notifications/$notificationId');

  /// Get recommended parking slots based on user preferences
  static Future<dynamic> getRecommendations() =>
      get('/bookings/recommendations');

  /// Get overdue bookings for company admin
  static Future<dynamic> getOverdueBookings() =>
      get('/company-admin/bookings/overdue');
}
