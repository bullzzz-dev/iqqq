import 'package:flutter/material.dart';
import '../services/api_service.dart';

class CartProvider extends ChangeNotifier {
  final _api = ApiService();
  
  List<Map<String, dynamic>> _items = [];
  double _subtotal = 0;
  double _tax = 0;
  double _total = 0;
  bool _isLoading = false;

  List<Map<String, dynamic>> get items => _items;
  double get subtotal => _subtotal;
  double get tax => _tax;
  double get total => _total;
  int get itemCount => _items.length;
  bool get isLoading => _isLoading;
  bool get isEmpty => _items.isEmpty;

  Future<void> loadCart() async {
    _isLoading = true;
    notifyListeners();

    try {
      final result = await _api.getCart();
      if (result['success'] == true) {
        // Handle both formats: result['data'] or result['cart'] or direct
        final data = result['data'] ?? result['cart'] ?? result;
        _items = List<Map<String, dynamic>>.from(data['items'] ?? []);
        _subtotal = double.tryParse(data['subtotal']?.toString() ?? '0') ?? 0;
        _tax = double.tryParse(data['tax']?.toString() ?? '0') ?? 0;
        _total = double.tryParse(data['total']?.toString() ?? '0') ?? 0;
      } else {
        _items = [];
        _subtotal = 0;
        _tax = 0;
        _total = 0;
      }
    } catch (e) {
      debugPrint('Error loading cart: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<Map<String, dynamic>> addToCart(int productId, {int qty = 1}) async {
    final result = await _api.addToCart(productId, qty);
    if (result['success'] == true) {
      await loadCart();
    }
    return result;
  }

  Future<Map<String, dynamic>> updateQty(int productId, int qty) async {
    final result = await _api.updateCart(productId, qty);
    if (result['success'] == true) {
      await loadCart();
    }
    return result;
  }

  Future<Map<String, dynamic>> removeItem(int productId) async {
    final result = await _api.removeFromCart(productId);
    if (result['success'] == true) {
      await loadCart();
    }
    return result;
  }

  Future<Map<String, dynamic>> checkout(String paymentMethod, {String? promoCode, String? notes}) async {
    _isLoading = true;
    notifyListeners();

    try {
      final result = await _api.checkout(paymentMethod, promoCode: promoCode, notes: notes);
      if (result['success'] == true) {
        _items = [];
        _subtotal = 0;
        _tax = 0;
        _total = 0;
      }
      return result;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<Map<String, dynamic>> validatePromo(String code) async {
    return await _api.validatePromo(code);
  }

  void clearCart() {
    _items = [];
    _subtotal = 0;
    _tax = 0;
    _total = 0;
    notifyListeners();
  }
}
