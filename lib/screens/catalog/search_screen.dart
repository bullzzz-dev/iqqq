import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';
import '../../services/api_service.dart';
import '../../providers/cart_provider.dart';
import '../../providers/auth_provider.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import 'product_detail_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _api = ApiService();
  final _searchController = TextEditingController();
  final _focusNode = FocusNode();
  
  List<dynamic> _results = [];
  bool _isLoading = false;
  bool _hasSearched = false;

  @override
  void initState() {
    super.initState();
    _focusNode.requestFocus();
  }

  Future<void> _search(String query) async {
    if (query.isEmpty) {
      setState(() {
        _results = [];
        _hasSearched = false;
      });
      return;
    }

    setState(() => _isLoading = true);
    
    final result = await _api.getProducts(search: query);
    
    setState(() {
      _isLoading = false;
      _hasSearched = true;
      _results = result['success'] == true ? (result['products'] ?? result['data'] ?? []) : [];
    });
  }

  Future<void> _addToCart(Map<String, dynamic> product) async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (!auth.isLoggedIn) {
      Helpers.showToast(context, 'Silakan login terlebih dahulu', isError: true);
      return;
    }

    final cart = Provider.of<CartProvider>(context, listen: false);
    final result = await cart.addToCart(int.parse(product['id'].toString()));
    
    if (!mounted) return;
    Helpers.showToast(
      context,
      result['success'] == true ? 'Ditambahkan ke keranjang' : (result['message'] ?? 'Gagal'),
      isError: result['success'] != true,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        titleSpacing: 0,
        title: Container(
          margin: const EdgeInsets.only(right: 16),
          child: TextField(
            controller: _searchController,
            focusNode: _focusNode,
            decoration: InputDecoration(
              hintText: 'Cari produk...',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              filled: true,
              fillColor: Colors.grey[100],
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              prefixIcon: const Icon(Icons.search, color: AppColors.textMuted),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchController.clear();
                        _search('');
                      },
                    )
                  : null,
            ),
            onChanged: (value) {
              Future.delayed(const Duration(milliseconds: 500), () {
                if (_searchController.text == value) {
                  _search(value);
                }
              });
            },
            onSubmitted: _search,
          ),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : !_hasSearched
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.search, size: 80, color: Colors.grey[300]),
                      const SizedBox(height: 16),
                      const Text('Ketik untuk mencari produk', style: TextStyle(color: AppColors.textMuted)),
                    ],
                  ),
                )
              : _results.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.inbox_outlined, size: 80, color: Colors.grey[300]),
                          const SizedBox(height: 16),
                          const Text('Produk tidak ditemukan', style: TextStyle(color: AppColors.textMuted)),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _results.length,
                      itemBuilder: (context, index) {
                        final product = _results[index];
                        return _buildProductTile(product);
                      },
                    ),
    );
  }

  Widget _buildProductTile(Map<String, dynamic> product) {
    final price = double.tryParse(product['sell_price']?.toString() ?? '0') ?? 0;
    final discount = double.tryParse(product['discount_percent']?.toString() ?? '0') ?? 0;
    final finalPrice = price * (1 - discount / 100);
    final stock = int.tryParse(product['stock']?.toString() ?? '0') ?? 0;
    final imageUrl = product['image_url'] ?? '${AppConfig.imageUrl}${product['image'] ?? 'default.png'}';

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ProductDetailScreen(productId: int.parse(product['id'].toString())),
        ),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 5)],
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: CachedNetworkImage(
                imageUrl: imageUrl,
                width: 70,
                height: 70,
                fit: BoxFit.cover,
                placeholder: (_, __) => Container(color: Colors.grey[200]),
                errorWidget: (_, __, ___) => Container(
                  color: Colors.grey[200],
                  child: const Icon(Icons.image_not_supported, color: Colors.grey),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(product['name'] ?? '', style: const TextStyle(fontWeight: FontWeight.w500), maxLines: 2, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 4),
                  if (discount > 0)
                    Text(Helpers.formatCurrency(price), style: const TextStyle(color: AppColors.textMuted, fontSize: 12, decoration: TextDecoration.lineThrough)),
                  Text(Helpers.formatCurrency(finalPrice), style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
                  if (stock == 0)
                    const Text('Stok Habis', style: TextStyle(color: AppColors.danger, fontSize: 12)),
                ],
              ),
            ),
            if (stock > 0)
              IconButton(
                icon: const Icon(Icons.add_shopping_cart, color: AppColors.primary),
                onPressed: () => _addToCart(product),
              ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    _focusNode.dispose();
    super.dispose();
  }
}
