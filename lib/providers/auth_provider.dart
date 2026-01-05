import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';

class AuthProvider extends ChangeNotifier {
  final _api = ApiService();
  
  Map<String, dynamic>? _user;
  bool _isLoading = false;
  bool _isLoggedIn = false;

  Map<String, dynamic>? get user => _user;
  bool get isLoading => _isLoading;
  bool get isLoggedIn => _isLoggedIn;
  String get userName => _user?['name'] ?? 'Guest';
  int get userPoints => int.tryParse(_user?['points']?.toString() ?? '0') ?? 0;

  AuthProvider() {
    _loadUser();
  }

  Future<void> _loadUser() async {
    final prefs = await SharedPreferences.getInstance();
    final userData = prefs.getString('user_data');
    final token = prefs.getString('auth_token');
    
    if (userData != null && token != null) {
      _user = jsonDecode(userData);
      _isLoggedIn = true;
      notifyListeners();
    }
  }

  Future<void> _saveUser() async {
    if (_user == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_data', jsonEncode(_user));
  }

  Future<Map<String, dynamic>> register(String name, String phone, String email, String password) async {
    _isLoading = true;
    notifyListeners();

    try {
      final result = await _api.register(name, phone, email, password);
      if (result['success'] == true) {
        return await login(phone, password);
      }
      return result;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<Map<String, dynamic>> login(String phone, String password) async {
    _isLoading = true;
    notifyListeners();

    try {
      final result = await _api.login(phone, password);
      if (result['success'] == true) {
        // API returns token and customer directly, not inside 'data'
        final token = result['token'] ?? result['data']?['token'];
        final customer = result['customer'] ?? result['data']?['customer'];
        
        if (token != null) {
          await _api.setToken(token);
        }
        if (customer != null) {
          _user = customer;
          _isLoggedIn = true;
          await _saveUser();
        }
      }
      return result;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    await _api.removeToken();
    _user = null;
    _isLoggedIn = false;
    notifyListeners();
  }

  Future<void> refreshProfile() async {
    if (!_isLoggedIn) return;
    final result = await _api.getProfile();
    if (result['success'] == true) {
      // Handle both formats: result['profile'] or result['data']
      final profile = result['profile'] ?? result['data'];
      if (profile != null) {
        _user = profile;
        await _saveUser();
        notifyListeners();
      }
    }
  }

  Future<Map<String, dynamic>> updateProfile(String name, String email, String? address) async {
    _isLoading = true;
    notifyListeners();

    try {
      final result = await _api.updateProfile(name, email, address);
      if (result['success'] == true) {
        await refreshProfile();
      }
      return result;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
