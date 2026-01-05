import 'dart:convert';
import 'dart:async';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/constants.dart';

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  // Timeout duration
  static const Duration _timeout = Duration(seconds: 15);

  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('auth_token');
  }

  Future<void> setToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', token);
  }

  Future<void> removeToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
    await prefs.remove('user_data');
  }

  Future<Map<String, String>> _headers({bool auth = false}) async {
    final headers = {'Content-Type': 'application/json', 'Accept': 'application/json'};
    if (auth) {
      final token = await getToken();
      if (token != null) headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  // Debug logger
  void _log(String message) {
    print('🔵 [ApiService] $message');
  }

  // AUTH
  Future<Map<String, dynamic>> register(String name, String phone, String email, String password) async {
    try {
      _log('=== REGISTER ===');
      _log('URL: ${AppConfig.baseUrl}/auth/register');
      _log('Data: name=$name, phone=$phone, email=$email');

      final res = await http.post(
        Uri.parse('${AppConfig.baseUrl}/auth/register'),
        headers: await _headers(),
        body: jsonEncode({'name': name, 'phone': phone, 'email': email, 'password': password}),
      ).timeout(_timeout);

      _log('Status: ${res.statusCode}');
      _log('Response: ${res.body}');

      return jsonDecode(res.body);
    } on TimeoutException {
      _log('❌ TIMEOUT');
      return {'success': false, 'message': 'Koneksi timeout. Periksa koneksi internet dan server.'};
    } catch (e) {
      _log('❌ ERROR: $e');
      return {'success': false, 'message': 'Koneksi gagal: $e'};
    }
  }

  Future<Map<String, dynamic>> login(String phone, String password) async {
    try {
      _log('=== LOGIN ===');
      _log('URL: ${AppConfig.baseUrl}/auth/login');
      _log('Phone: $phone');

      final res = await http.post(
        Uri.parse('${AppConfig.baseUrl}/auth/login'),
        headers: await _headers(),
        body: jsonEncode({'phone': phone, 'password': password}),
      ).timeout(_timeout);

      _log('Status: ${res.statusCode}');
      _log('Response: ${res.body}');

      return jsonDecode(res.body);
    } on TimeoutException {
      _log('❌ TIMEOUT');
      return {'success': false, 'message': 'Koneksi timeout. Periksa koneksi internet dan server.'};
    } catch (e) {
      _log('❌ ERROR: $e');
      return {'success': false, 'message': 'Koneksi gagal: $e'};
    }
  }

  // HOME
  Future<Map<String, dynamic>> getHome() async {
    try {
      _log('=== GET HOME ===');
      _log('URL: ${AppConfig.baseUrl}/home');

      final res = await http.get(
        Uri.parse('${AppConfig.baseUrl}/home'), 
        headers: await _headers()
      ).timeout(_timeout);

      _log('Status: ${res.statusCode}');
      _log('Response length: ${res.body.length} chars');

      return jsonDecode(res.body);
    } on TimeoutException {
      _log('❌ TIMEOUT');
      return {'success': false, 'message': 'Koneksi timeout'};
    } catch (e) {
      _log('❌ ERROR: $e');
      return {'success': false, 'message': 'Koneksi gagal: $e'};
    }
  }

  // CATEGORIES
  Future<Map<String, dynamic>> getCategories() async {
    try {
      _log('=== GET CATEGORIES ===');
      _log('URL: ${AppConfig.baseUrl}/categories');

      final res = await http.get(
        Uri.parse('${AppConfig.baseUrl}/categories'), 
        headers: await _headers()
      ).timeout(_timeout);

      _log('Status: ${res.statusCode}');

      return jsonDecode(res.body);
    } on TimeoutException {
      _log('❌ TIMEOUT');
      return {'success': false, 'message': 'Koneksi timeout'};
    } catch (e) {
      _log('❌ ERROR: $e');
      return {'success': false, 'message': 'Koneksi gagal: $e'};
    }
  }

  // PRODUCTS
  Future<Map<String, dynamic>> getProducts({int? categoryId, String? search, int page = 1}) async {
    try {
      final params = <String, String>{'page': '$page'};
      if (categoryId != null) params['category'] = '$categoryId';
      if (search != null && search.isNotEmpty) params['search'] = search;
      
      final uri = Uri.parse('${AppConfig.baseUrl}/products').replace(queryParameters: params);
      
      _log('=== GET PRODUCTS ===');
      _log('URL: $uri');

      final res = await http.get(uri, headers: await _headers()).timeout(_timeout);

      _log('Status: ${res.statusCode}');

      return jsonDecode(res.body);
    } on TimeoutException {
      _log('❌ TIMEOUT');
      return {'success': false, 'message': 'Koneksi timeout'};
    } catch (e) {
      _log('❌ ERROR: $e');
      return {'success': false, 'message': 'Koneksi gagal: $e'};
    }
  }

  Future<Map<String, dynamic>> getProductDetail(int id) async {
    try {
      _log('=== GET PRODUCT DETAIL ===');
      _log('URL: ${AppConfig.baseUrl}/products/$id');

      final res = await http.get(
        Uri.parse('${AppConfig.baseUrl}/products/$id'), 
        headers: await _headers()
      ).timeout(_timeout);

      _log('Status: ${res.statusCode}');

      return jsonDecode(res.body);
    } on TimeoutException {
      _log('❌ TIMEOUT');
      return {'success': false, 'message': 'Koneksi timeout'};
    } catch (e) {
      _log('❌ ERROR: $e');
      return {'success': false, 'message': 'Koneksi gagal: $e'};
    }
  }

  // CART
  Future<Map<String, dynamic>> getCart() async {
    try {
      _log('=== GET CART ===');
      _log('URL: ${AppConfig.baseUrl}/cart');

      final res = await http.get(
        Uri.parse('${AppConfig.baseUrl}/cart'), 
        headers: await _headers(auth: true)
      ).timeout(_timeout);

      _log('Status: ${res.statusCode}');

      return jsonDecode(res.body);
    } on TimeoutException {
      _log('❌ TIMEOUT');
      return {'success': false, 'message': 'Koneksi timeout'};
    } catch (e) {
      _log('❌ ERROR: $e');
      return {'success': false, 'message': 'Koneksi gagal: $e'};
    }
  }

  Future<Map<String, dynamic>> addToCart(int productId, int qty) async {
    try {
      _log('=== ADD TO CART ===');
      _log('URL: ${AppConfig.baseUrl}/cart');
      _log('Product ID: $productId, Qty: $qty');

      final res = await http.post(
        Uri.parse('${AppConfig.baseUrl}/cart'),
        headers: await _headers(auth: true),
        body: jsonEncode({'product_id': productId, 'quantity': qty}),
      ).timeout(_timeout);

      _log('Status: ${res.statusCode}');
      _log('Response: ${res.body}');

      return jsonDecode(res.body);
    } on TimeoutException {
      _log('❌ TIMEOUT');
      return {'success': false, 'message': 'Koneksi timeout'};
    } catch (e) {
      _log('❌ ERROR: $e');
      return {'success': false, 'message': 'Koneksi gagal: $e'};
    }
  }

  Future<Map<String, dynamic>> updateCart(int productId, int qty) async {
    try {
      _log('=== UPDATE CART ===');
      _log('URL: ${AppConfig.baseUrl}/cart/$productId');

      final res = await http.put(
        Uri.parse('${AppConfig.baseUrl}/cart/$productId'),
        headers: await _headers(auth: true),
        body: jsonEncode({'quantity': qty}),
      ).timeout(_timeout);

      _log('Status: ${res.statusCode}');

      return jsonDecode(res.body);
    } on TimeoutException {
      _log('❌ TIMEOUT');
      return {'success': false, 'message': 'Koneksi timeout'};
    } catch (e) {
      _log('❌ ERROR: $e');
      return {'success': false, 'message': 'Koneksi gagal: $e'};
    }
  }

  Future<Map<String, dynamic>> removeFromCart(int productId) async {
    try {
      _log('=== REMOVE FROM CART ===');
      _log('URL: ${AppConfig.baseUrl}/cart/$productId');

      final res = await http.delete(
        Uri.parse('${AppConfig.baseUrl}/cart/$productId'),
        headers: await _headers(auth: true),
      ).timeout(_timeout);

      _log('Status: ${res.statusCode}');

      return jsonDecode(res.body);
    } on TimeoutException {
      _log('❌ TIMEOUT');
      return {'success': false, 'message': 'Koneksi timeout'};
    } catch (e) {
      _log('❌ ERROR: $e');
      return {'success': false, 'message': 'Koneksi gagal: $e'};
    }
  }

  // CHECKOUT
  Future<Map<String, dynamic>> checkout(String paymentMethod, {String? promoCode, String? notes}) async {
    try {
      _log('=== CHECKOUT ===');
      _log('URL: ${AppConfig.baseUrl}/checkout');
      _log('Payment Method: $paymentMethod');

      final res = await http.post(
        Uri.parse('${AppConfig.baseUrl}/checkout'),
        headers: await _headers(auth: true),
        body: jsonEncode({
          'payment_method': paymentMethod,
          'promo_code': promoCode,
          'notes': notes,
          'order_type': 'pickup',
        }),
      ).timeout(_timeout);

      _log('Status: ${res.statusCode}');
      _log('Response: ${res.body}');

      return jsonDecode(res.body);
    } on TimeoutException {
      _log('❌ TIMEOUT');
      return {'success': false, 'message': 'Koneksi timeout'};
    } catch (e) {
      _log('❌ ERROR: $e');
      return {'success': false, 'message': 'Koneksi gagal: $e'};
    }
  }

  Future<Map<String, dynamic>> validatePromo(String code) async {
    try {
      _log('=== VALIDATE PROMO ===');
      _log('URL: ${AppConfig.baseUrl}/validate-promo');
      _log('Code: $code');

      final res = await http.post(
        Uri.parse('${AppConfig.baseUrl}/validate-promo'),
        headers: await _headers(auth: true),
        body: jsonEncode({'code': code}),
      ).timeout(_timeout);

      _log('Status: ${res.statusCode}');
      _log('Response: ${res.body}');

      return jsonDecode(res.body);
    } on TimeoutException {
      _log('❌ TIMEOUT');
      return {'success': false, 'message': 'Koneksi timeout'};
    } catch (e) {
      _log('❌ ERROR: $e');
      return {'success': false, 'message': 'Koneksi gagal: $e'};
    }
  }

  // ORDERS
  Future<Map<String, dynamic>> getOrders({String? status}) async {
    try {
      final params = <String, String>{};
      if (status != null) params['status'] = status;
      
      final uri = Uri.parse('${AppConfig.baseUrl}/orders').replace(queryParameters: params.isEmpty ? null : params);
      
      _log('=== GET ORDERS ===');
      _log('URL: $uri');

      final res = await http.get(uri, headers: await _headers(auth: true)).timeout(_timeout);

      _log('Status: ${res.statusCode}');

      return jsonDecode(res.body);
    } on TimeoutException {
      _log('❌ TIMEOUT');
      return {'success': false, 'message': 'Koneksi timeout'};
    } catch (e) {
      _log('❌ ERROR: $e');
      return {'success': false, 'message': 'Koneksi gagal: $e'};
    }
  }

  Future<Map<String, dynamic>> getOrderDetail(int id) async {
    try {
      _log('=== GET ORDER DETAIL ===');
      _log('URL: ${AppConfig.baseUrl}/orders/$id');

      final res = await http.get(
        Uri.parse('${AppConfig.baseUrl}/orders/$id'), 
        headers: await _headers(auth: true)
      ).timeout(_timeout);

      _log('Status: ${res.statusCode}');

      return jsonDecode(res.body);
    } on TimeoutException {
      _log('❌ TIMEOUT');
      return {'success': false, 'message': 'Koneksi timeout'};
    } catch (e) {
      _log('❌ ERROR: $e');
      return {'success': false, 'message': 'Koneksi gagal: $e'};
    }
  }

  // PROFILE
  Future<Map<String, dynamic>> getProfile() async {
    try {
      _log('=== GET PROFILE ===');
      _log('URL: ${AppConfig.baseUrl}/profile');

      final res = await http.get(
        Uri.parse('${AppConfig.baseUrl}/profile'), 
        headers: await _headers(auth: true)
      ).timeout(_timeout);

      _log('Status: ${res.statusCode}');

      return jsonDecode(res.body);
    } on TimeoutException {
      _log('❌ TIMEOUT');
      return {'success': false, 'message': 'Koneksi timeout'};
    } catch (e) {
      _log('❌ ERROR: $e');
      return {'success': false, 'message': 'Koneksi gagal: $e'};
    }
  }

  Future<Map<String, dynamic>> updateProfile(String name, String email, String? address) async {
    try {
      _log('=== UPDATE PROFILE ===');
      _log('URL: ${AppConfig.baseUrl}/profile');

      final res = await http.put(
        Uri.parse('${AppConfig.baseUrl}/profile'),
        headers: await _headers(auth: true),
        body: jsonEncode({'name': name, 'email': email, 'address': address}),
      ).timeout(_timeout);

      _log('Status: ${res.statusCode}');
      _log('Response: ${res.body}');

      return jsonDecode(res.body);
    } on TimeoutException {
      _log('❌ TIMEOUT');
      return {'success': false, 'message': 'Koneksi timeout'};
    } catch (e) {
      _log('❌ ERROR: $e');
      return {'success': false, 'message': 'Koneksi gagal: $e'};
    }
  }
}