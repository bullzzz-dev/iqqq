import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../auth/login_screen.dart';
import 'order_detail_screen.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _api = ApiService();
  List<dynamic> _orders = [];
  bool _isLoading = true;
  String? _currentStatus;

  final _tabs = [
    {'label': 'Semua', 'status': null},
    {'label': 'Pending', 'status': 'pending'},
    {'label': 'Diproses', 'status': 'processing'},
    {'label': 'Siap Ambil', 'status': 'ready'},
    {'label': 'Selesai', 'status': 'completed'},
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        _currentStatus = _tabs[_tabController.index]['status'];
        _loadOrders();
      }
    });
    _loadOrders();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadOrders() async {
    setState(() => _isLoading = true);
    final result = await _api.getOrders(status: _currentStatus);
    if (result['success'] == true && result['data'] != null) {
      setState(() => _orders = result['data']);
    } else {
      setState(() => _orders = []);
    }
    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);

    if (!auth.isLoggedIn) {
      return Scaffold(
        appBar: AppBar(title: const Text('Pesanan Saya')),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.receipt_long_outlined, size: 80, color: AppColors.textMuted),
              const SizedBox(height: 16),
              const Text('Silakan login untuk melihat pesanan'),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen())),
                child: const Text('Login'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pesanan Saya'),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textMuted,
          indicatorColor: AppColors.primary,
          tabs: _tabs.map((t) => Tab(text: t['label'] as String)).toList(),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _loadOrders,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _orders.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.receipt_long_outlined, size: 80, color: Colors.grey[300]),
                        const SizedBox(height: 16),
                        const Text('Belum ada pesanan', style: TextStyle(fontSize: 16)),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _orders.length,
                    itemBuilder: (context, index) => _OrderCard(order: _orders[index], onTap: () {
                      Navigator.push(context, MaterialPageRoute(
                        builder: (_) => OrderDetailScreen(orderId: int.parse(_orders[index]['id'].toString())),
                      )).then((_) => _loadOrders());
                    }),
                  ),
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  final Map<String, dynamic> order;
  final VoidCallback onTap;
  const _OrderCard({required this.order, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final status = order['order_status'] ?? 'pending';
    final total = double.tryParse(order['total']?.toString() ?? '0') ?? 0;
    final paymentMethod = order['payment_method'] ?? 'cash';

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(order['invoice_number'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Helpers.getStatusColor(status).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(Helpers.getStatusText(status), style: TextStyle(color: Helpers.getStatusColor(status), fontSize: 12, fontWeight: FontWeight.w500)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(paymentMethod == 'qris' ? Icons.qr_code_2 : Icons.payments_outlined, size: 16, color: AppColors.textMuted),
                const SizedBox(width: 6),
                Text(paymentMethod == 'qris' ? 'QRIS' : 'Bayar di Tempat', style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                const Spacer(),
                Text(Helpers.formatDateTime(order['created_at']), style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
              ],
            ),
            const Divider(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Total', style: TextStyle(color: AppColors.textSecondary)),
                Text(Helpers.formatCurrency(total), style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary, fontSize: 16)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
