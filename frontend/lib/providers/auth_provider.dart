import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import '../services/api_service.dart';

class AuthProvider extends ChangeNotifier {
  Map<String, dynamic>? _user;
  String? _token;

  AuthProvider() {
    ApiService.onUnauthorized = () {
      if (isAuthenticated) {
        logout();
      }
    };
  }

  Map<String, dynamic>? get user => _user;
  UserModel? get currentUser => _user != null ? UserModel.fromJson(_user!) : null;
  String? get token => _token;
  bool get isAuthenticated => _token != null && _token!.isNotEmpty && _user != null;
  String get role => (_user?['role'] ?? 'CUSTOMER').toString().toUpperCase();

  Future<void> loadSavedAuth() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('token');
    final uStr = prefs.getString('user');
    if (uStr != null && uStr.isNotEmpty) {
      try {
        _user = jsonDecode(uStr) as Map<String, dynamic>;
      } catch (_) {
        _user = null;
        _token = null;
      }
    }
    notifyListeners();
  }

  Future<void> login(String email, String password) async {
    final data = await ApiService.post(
      '/auth/login',
      {'email': email, 'password': password},
      auth: false,
    );
    _token = data['token']?.toString();
    _user = Map<String, dynamic>.from(data['user'] as Map);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', _token!);
    await prefs.setString('user', jsonEncode(_user));
    notifyListeners();
  }

  Future<void> logout() async {
    _token = null;
    _user = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    await prefs.remove('user');
    notifyListeners();
  }
}
