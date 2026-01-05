import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../providers/cart_provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../auth/login_screen.dart';

class ProductDetailScreen extends StatefulWidget {
  final int productId;
  const ProductDetailScreen({super.key, required this.productId});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  final _api = ApiService();
  Map<String, dynamic>? _product;
  bool _isLoading = true;
  int _qty = 1;

  @override
  void initState() {
    super.initState();
    _loadProduct();
  }

  Future<void> _loadProduct() async {
    final result = await _api.getProductDetail(widget.productId);
    if (result['success'] == true) {
      setState(() => _product = result['product'] ?? result['data']);
    }
    setState(() => _isLoading = false);
  }

  Future<void> _addToCart() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (!auth.isLoggedIn) {
      Helpers.showToast(context, 'Silakan login terlebih dahulu', isError: true);
      Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
      return;
    }

    final cart = Provider.of<CartProvider>(context, listen: false);
    final result = await cart.addToCart(widget.productId, qty: _qty);
    
    if (!mounted) return;
    if (result['success'] == true) {
      Helpers.showToast(context, 'Berhasil ditambahkan ke keranjang');
    } else {
      Helpers.showToast(context, result['message'] ?? 'Gagal menambahkan', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (_product == null) {
      return Scaffold(appBar: AppBar(), body: const Center(child: Text('Produk tidak ditemukan')));
    }

    final price = double.tryParse(_product!['sell_price']?.toString() ?? '0') ?? 0;
    final discount = double.tryParse(_product!['discount_percent']?.toString() ?? '0') ?? 0;
    final finalPrice = price * (1 - discount / 100);
    final stock = int.tryParse(_product!['stock']?.toString() ?? '0') ?? 0;
    final imageUrl = _product!['image_url'] ?? '${AppConfig.imageUrl}${_product!['image'] ?? 'default.png'}';

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(title: const Text('Detail Produk')),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image
            AspectRatio(
              aspectRatio: 1,
              child: Stack(
                children: [
                  CachedNetworkImage(
                    imageUrl: imageUrl,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => Container(color: Colors.grey[200]),
                    errorWidget: (_, __, ___) => Container(color: Colors.grey[200], child: const Icon(Icons.image_not_supported, size: 50)),
                  ),
                  if (discount > 0)
                    Positioned(
                      top: 16,
                      left: 16,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(color: AppColors.danger, borderRadius: BorderRadius.circular(8)),
                        child: Text('-${discount.toInt()}%', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      ),
                    ),
                ],
              ),
            ),
            
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Category
                  if (_product!['category_name'] != null)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(6)),
                      child: Text(_product!['category_name'], style: const TextStyle(color: AppColors.primary, fontSize: 12)),
                    ),
                  
                  // Name
                  Text(_product!['name'] ?? '', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  
                  // SKU
                  Text('SKU: ${_product!['sku'] ?? '-'}', style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
                  const SizedBox(height: 16),
                  
                  // Price
                  Row(
                    children: [
                      Text(Helpers.formatCurrency(finalPrice), style: const TextStyle(color: AppColors.primary, fontSize: 28, fontWeight: FontWeight.bold)),
                      if (discount > 0) ...[
                        const SizedBox(width: 12),
                        Text(Helpers.formatCurrency(price), style: const TextStyle(color: AppColors.textMuted, fontSize: 16, decoration: TextDecoration.lineThrough)),
                      ],
                    ],
                  ),
                  const SizedBox(height: 16),
                  
                  // Stock
                  Row(
                    children: [
                      Icon(stock > 0 ? Icons.check_circle : Icons.cancel, color: stock > 0 ? AppColors.secondary : AppColors.danger, size: 20),
                      const SizedBox(width: 8),
                      Text(stock > 0 ? 'Stok tersedia: $stock ${_product!['unit'] ?? 'pcs'}' : 'Stok habis', style: TextStyle(color: stock > 0 ? AppColors.secondary : AppColors.danger, fontWeight: FontWeight.w500)),
                    ],
                  ),
                  const SizedBox(height: 24),
                  
                  // Description
                  if (_product!['description'] != null && _product!['description'].toString().isNotEmpty) ...[
                    const Text('Deskripsi', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Text(_product!['description'], style: const TextStyle(color: AppColors.textSecondary, height: 1.5)),
                    const SizedBox(height: 24),
                  ],
                  
                  // Quantity Selector
                  if (stock > 0) ...[
                    const Text('Jumlah', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _qtyButton(Icons.remove, () {
                          if (_qty > 1) setState(() => _qty--);
                        }),
                        Container(
                          width: 60,
                          alignment: Alignment.center,
                          child: Text('$_qty', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        ),
                        _qtyButton(Icons.add, () {
                          if (_qty < stock) setState(() => _qty++);
                        }),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: stock > 0
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: ElevatedButton(
                  onPressed: _addToCart,
                  style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.shopping_cart_outlined),
                      const SizedBox(width: 8),
                      Text('Tambah ke Keranjang - ${Helpers.formatCurrency(finalPrice * _qty)}'),
                    ],
                  ),
                ),
              ),
            )
          : null,
    );
  }

  Widget _qtyButton(IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(8)),
        child: Icon(icon, color: AppColors.primary),
      ),
    );
  }
}
