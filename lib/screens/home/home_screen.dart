import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../providers/auth_provider.dart';
import '../../providers/cart_provider.dart';
import '../../services/api_service.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../catalog/catalog_screen.dart';
import '../catalog/product_detail_screen.dart';
import '../catalog/search_screen.dart';
import '../auth/login_screen.dart';
import '../orders/orders_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _api = ApiService();
  List<dynamic> _categories = [];
  List<dynamic> _featuredProducts = [];
  List<dynamic> _promos = [];
  bool _isLoading = true;
  int _currentBanner = 0;
  final PageController _bannerController = PageController(viewportFraction: 0.92);

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _bannerController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    
    final result = await _api.getHome();
    if (result['success'] == true && result['data'] != null) {
      setState(() {
        _categories = result['data']['categories'] ?? [];
        _featuredProducts = result['data']['featured_products'] ?? [];
        _promos = result['data']['promos'] ?? [];
      });
    }
    
    setState(() => _isLoading = false);
  }

  Future<void> _addToCart(Map<String, dynamic> product) async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (!auth.isLoggedIn) {
      Helpers.showToast(context, 'Silakan login terlebih dahulu', isError: true);
      Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
      return;
    }

    final cart = Provider.of<CartProvider>(context, listen: false);
    final result = await cart.addToCart(int.parse(product['id'].toString()));
    
    if (!mounted) return;
    if (result['success'] == true) {
      Helpers.showToast(context, 'Berhasil ditambahkan ke keranjang');
    } else {
      Helpers.showToast(context, result['message'] ?? 'Gagal menambahkan', isError: true);
    }
  }

  void _navigateToOrders() {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (!auth.isLoggedIn) {
      Helpers.showToast(context, 'Silakan login terlebih dahulu', isError: true);
      Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
      return;
    }
    Navigator.push(context, MaterialPageRoute(builder: (_) => const OrdersScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadData,
          child: CustomScrollView(
            slivers: [
              // App Bar dengan Search
              SliverToBoxAdapter(child: _buildHeader()),
              
              // Banner Promo - Swipeable
              if (_promos.isNotEmpty)
                SliverToBoxAdapter(child: _buildBannerSlider()),
              
              // Menu Cepat - Clickable
              SliverToBoxAdapter(child: _buildQuickMenu()),
              
              // Kategori
              SliverToBoxAdapter(child: _buildCategories()),
              
              // Promo Spesial
              if (_promos.isNotEmpty)
                SliverToBoxAdapter(child: _buildPromoCards()),
              
              // Produk Pilihan
              SliverToBoxAdapter(child: _buildSectionHeader('Produk Pilihan', onSeeAll: () {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const CatalogScreen()));
              })),
              
              // Grid Produk
              _buildProductGrid(),
              
              // Spacing bottom
              const SliverToBoxAdapter(child: SizedBox(height: 100)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primary, AppColors.primary.withOpacity(0.8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.store, color: AppColors.primary, size: 28),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'ALMAHYRA MART',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
                    ),
                    Consumer<AuthProvider>(
                      builder: (context, auth, _) => Text(
                        auth.isLoggedIn ? 'Hai, ${auth.userName.split(' ').first}!' : 'Selamat datang!',
                        style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
              Consumer<AuthProvider>(
                builder: (context, auth, _) => auth.isLoggedIn
                    ? Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.amber,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.stars, color: Colors.white, size: 16),
                            const SizedBox(width: 4),
                            Text(
                              '${Helpers.formatNumber(auth.userPoints)}',
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                            ),
                          ],
                        ),
                      )
                    : TextButton(
                        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen())),
                        style: TextButton.styleFrom(
                          backgroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                        ),
                        child: const Text('Masuk', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
                      ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          
          // Search Bar
          GestureDetector(
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SearchScreen())),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(25),
              ),
              child: Row(
                children: [
                  Icon(Icons.search, color: Colors.grey[400]),
                  const SizedBox(width: 12),
                  Text('Cari produk di ALMAHYRA MART', style: TextStyle(color: Colors.grey[400], fontSize: 14)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBannerSlider() {
    if (_promos.isEmpty) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(top: 16),
      height: 160,
      child: Column(
        children: [
          Expanded(
            child: PageView.builder(
              controller: _bannerController,
              itemCount: _promos.length,
              onPageChanged: (index) => setState(() => _currentBanner = index),
              itemBuilder: (context, index) {
                final promo = _promos[index];
                final colors = [
                  [const Color(0xFFEF4444), const Color(0xFFF87171)],
                  [const Color(0xFF3B82F6), const Color(0xFF60A5FA)],
                  [const Color(0xFF10B981), const Color(0xFF34D399)],
                  [const Color(0xFFF59E0B), const Color(0xFFFBBF24)],
                  [const Color(0xFF8B5CF6), const Color(0xFFA78BFA)],
                ];
                return GestureDetector(
                  onTap: () {
                    // Navigate to promo detail or catalog with promo
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const CatalogScreen()));
                  },
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: colors[index % colors.length],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Stack(
                      children: [
                        Positioned(
                          right: -30,
                          bottom: -30,
                          child: Icon(Icons.local_offer, size: 150, color: Colors.white.withOpacity(0.15)),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.25),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  promo['code'] ?? 'PROMO',
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                promo['name'] ?? 'Promo Spesial',
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Diskon ${promo['value'] ?? '10'}${promo['type'] == 'percentage' ? '%' : ''}',
                                style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 14),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(_promos.length, (index) => AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: _currentBanner == index ? 24 : 8,
              height: 8,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                color: _currentBanner == index ? AppColors.primary : Colors.grey[300],
              ),
            )),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickMenu() {
    final menus = [
      {'icon': Icons.local_offer, 'label': 'Promo', 'color': const Color(0xFFEF4444), 'action': 'promo'},
      {'icon': Icons.flash_on, 'label': 'Flash Sale', 'color': const Color(0xFFF59E0B), 'action': 'flash'},
      {'icon': Icons.card_giftcard, 'label': 'Voucher', 'color': const Color(0xFF8B5CF6), 'action': 'voucher'},
      {'icon': Icons.history, 'label': 'Riwayat', 'color': const Color(0xFF3B82F6), 'action': 'history'},
    ];

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.symmetric(vertical: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: menus.map((menu) => GestureDetector(
          onTap: () {
            switch (menu['action']) {
              case 'promo':
              case 'flash':
              case 'voucher':
                Navigator.push(context, MaterialPageRoute(builder: (_) => const CatalogScreen()));
                break;
              case 'history':
                _navigateToOrders();
                break;
            }
          },
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: (menu['color'] as Color).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(menu['icon'] as IconData, color: menu['color'] as Color, size: 26),
              ),
              const SizedBox(height: 10),
              Text(menu['label'] as String, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
            ],
          ),
        )).toList(),
      ),
    );
  }

  Widget _buildCategories() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('Kategori', onSeeAll: () {
          Navigator.push(context, MaterialPageRoute(builder: (_) => const CatalogScreen()));
        }),
        SizedBox(
          height: 110,
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: _categories.length,
                  itemBuilder: (context, index) {
                    final cat = _categories[index];
                    final colors = [
                      const Color(0xFF3B82F6), const Color(0xFF10B981), const Color(0xFFF59E0B), 
                      const Color(0xFF8B5CF6), const Color(0xFFEF4444), const Color(0xFF14B8A6), 
                      const Color(0xFFEC4899), const Color(0xFF6366F1),
                    ];
                    return GestureDetector(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => CatalogScreen(categoryId: int.tryParse(cat['id'].toString()))),
                      ),
                      child: Container(
                        width: 80,
                        margin: const EdgeInsets.symmetric(horizontal: 6),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 60,
                              height: 60,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [colors[index % colors.length], colors[index % colors.length].withOpacity(0.7)],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: const Icon(Icons.category, color: Colors.white, size: 28),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              cat['name'] ?? '',
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildPromoCards() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('Promo Spesial', onSeeAll: () {
          Navigator.push(context, MaterialPageRoute(builder: (_) => const CatalogScreen()));
        }),
        SizedBox(
          height: 100,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: _promos.length,
            itemBuilder: (context, index) {
              final promo = _promos[index];
              return GestureDetector(
                onTap: () {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const CatalogScreen()));
                },
                child: Container(
                  width: 220,
                  margin: const EdgeInsets.symmetric(horizontal: 6),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [AppColors.primary, AppColors.primary.withOpacity(0.8)],
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.25),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(promo['code'] ?? '', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        promo['name'] ?? '',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildSectionHeader(String title, {VoidCallback? onSeeAll}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          if (onSeeAll != null)
            GestureDetector(
              onTap: onSeeAll,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Text('Lihat Semua', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600, fontSize: 12)),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildProductGrid() {
    if (_isLoading) {
      return const SliverToBoxAdapter(child: Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator())));
    }

    if (_featuredProducts.isEmpty) {
      return const SliverToBoxAdapter(child: Center(child: Padding(padding: EdgeInsets.all(20), child: Text('Belum ada produk'))));
    }

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 0.72,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) => _ProductCard(
            product: _featuredProducts[index],
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => ProductDetailScreen(productId: int.parse(_featuredProducts[index]['id'].toString()))),
            ),
            onAddToCart: () => _addToCart(_featuredProducts[index]),
          ),
          childCount: _featuredProducts.length > 10 ? 10 : _featuredProducts.length,
        ),
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  final Map<String, dynamic> product;
  final VoidCallback? onTap;
  final VoidCallback? onAddToCart;

  const _ProductCard({required this.product, this.onTap, this.onAddToCart});

  @override
  Widget build(BuildContext context) {
    final price = double.tryParse(product['sell_price']?.toString() ?? product['price']?.toString() ?? '0') ?? 0;
    final discount = double.tryParse(product['discount_percent']?.toString() ?? '0') ?? 0;
    final finalPrice = price * (1 - discount / 100);
    final stock = int.tryParse(product['stock']?.toString() ?? '0') ?? 0;
    
    // Build image URL - prioritize image_url from API
    String imageUrl = _buildImageUrl(product);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 10, offset: const Offset(0, 2))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image
            Expanded(
              flex: 3,
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
                    child: Container(
                      width: double.infinity,
                      height: double.infinity,
                      color: Colors.grey[100],
                      child: imageUrl.isNotEmpty
                          ? CachedNetworkImage(
                              imageUrl: imageUrl,
                              fit: BoxFit.cover,
                              placeholder: (_, __) => Center(
                                child: Icon(Icons.image, color: Colors.grey[300], size: 40),
                              ),
                              errorWidget: (_, __, ___) => Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.image_not_supported, color: Colors.grey[400], size: 36),
                                    const SizedBox(height: 4),
                                    Text('No Image', style: TextStyle(color: Colors.grey[400], fontSize: 10)),
                                  ],
                                ),
                              ),
                            )
                          : Center(
                              child: Icon(Icons.image, color: Colors.grey[300], size: 40),
                            ),
                    ),
                  ),
                  if (discount > 0)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text('-${discount.toInt()}%', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  if (stock <= 0)
                    Positioned.fill(
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.5),
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
                        ),
                        child: const Center(
                          child: Text('Stok Habis', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            
            // Info
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product['name'] ?? '',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, height: 1.3),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const Spacer(),
                    if (discount > 0)
                      Text(
                        Helpers.formatCurrency(price),
                        style: TextStyle(color: Colors.grey[400], fontSize: 10, decoration: TextDecoration.lineThrough),
                      ),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            Helpers.formatCurrency(finalPrice),
                            style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                        ),
                        if (stock > 0 && onAddToCart != null)
                          GestureDetector(
                            onTap: onAddToCart,
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(Icons.add_shopping_cart, color: Colors.white, size: 18),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _buildImageUrl(Map<String, dynamic> product) {
    // Check if image_url exists and is valid
    if (product['image_url'] != null && product['image_url'].toString().isNotEmpty) {
      String url = product['image_url'].toString();
      // Make sure it's not pointing to default.png if there's actual image
      if (!url.contains('default.png') || product['image'] == null) {
        return url;
      }
    }
    
    // Build URL from image field
    if (product['image'] != null && product['image'].toString().isNotEmpty) {
      return '${AppConfig.imageUrl}${product['image']}';
    }
    
    // Default image
    return '${AppConfig.imageUrl}default.png';
  }
}
