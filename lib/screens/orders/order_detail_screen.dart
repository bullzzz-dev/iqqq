import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../services/api_service.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';

class OrderDetailScreen extends StatefulWidget {
  final int orderId;
  const OrderDetailScreen({super.key, required this.orderId});

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  final _api = ApiService();
  Map<String, dynamic>? _order;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadOrder();
  }

  Future<void> _loadOrder() async {
    final result = await _api.getOrderDetail(widget.orderId);
    if (result['success'] == true && result['data'] != null) {
      setState(() => _order = result['data']);
    }
    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (_order == null) {
      return Scaffold(appBar: AppBar(), body: const Center(child: Text('Pesanan tidak ditemukan')));
    }

    final status = _order!['order_status'] ?? 'pending';
    final paymentMethod = _order!['payment_method'] ?? 'cash';
    final paymentStatus = _order!['payment_status'] ?? 'pending';
    final total = double.tryParse(_order!['total']?.toString() ?? '0') ?? 0;
    final subtotal = double.tryParse(_order!['subtotal']?.toString() ?? '0') ?? 0;
    final tax = double.tryParse(_order!['tax']?.toString() ?? '0') ?? 0;
    final discount = double.tryParse(_order!['discount']?.toString() ?? '0') ?? 0;
    final items = _order!['items'] as List? ?? [];

    return Scaffold(
      appBar: AppBar(title: const Text('Detail Pesanan')),
      body: RefreshIndicator(
        onRefresh: _loadOrder,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Status
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Helpers.getStatusColor(status).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    Icon(_getStatusIcon(status), size: 50, color: Helpers.getStatusColor(status)),
                    const SizedBox(height: 12),
                    Text(Helpers.getStatusText(status), style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Helpers.getStatusColor(status))),
                    const SizedBox(height: 4),
                    Text(_getStatusDescription(status), style: const TextStyle(color: AppColors.textSecondary, fontSize: 13), textAlign: TextAlign.center),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Invoice Info
              _sectionTitle('Informasi Pesanan'),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                child: Column(
                  children: [
                    _infoRow('No. Invoice', _order!['invoice_number'] ?? ''),
                    _infoRow('Tanggal', Helpers.formatDateTime(_order!['created_at'])),
                    _infoRow('Metode Bayar', paymentMethod == 'qris' ? 'QRIS' : 'Bayar di Tempat'),
                    _infoRow('Status Bayar', paymentStatus == 'paid' ? 'Lunas' : 'Belum Bayar'),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // QRIS for unpaid orders
              if (paymentMethod == 'qris' && paymentStatus != 'paid' && status != 'cancelled') ...[
                _sectionTitle('Pembayaran QRIS'),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                  child: Column(
                    children: [
                      QrImageView(data: 'ALMAHYRA-MART|${_order!['invoice_number']}|$total', version: QrVersions.auto, size: 180),
                      const SizedBox(height: 16),
                      Text('Total: ${Helpers.formatCurrency(total)}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.primary)),
                      const SizedBox(height: 8),
                      const Text('Scan dengan e-wallet atau mobile banking', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
              ],

              // Items
              _sectionTitle('Produk (${items.length} item)'),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                child: Column(
                  children: items.map<Widget>((item) {
                    final price = double.tryParse(item['price']?.toString() ?? '0') ?? 0;
                    final qty = int.tryParse(item['quantity']?.toString() ?? '1') ?? 1;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        children: [
                          Expanded(child: Text(item['product_name'] ?? '', style: const TextStyle(fontWeight: FontWeight.w500))),
                          Text('x$qty', style: const TextStyle(color: AppColors.textSecondary)),
                          const SizedBox(width: 16),
                          Text(Helpers.formatCurrency(price * qty), style: const TextStyle(fontWeight: FontWeight.w500)),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 24),

              // Summary
              _sectionTitle('Ringkasan Pembayaran'),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                child: Column(
                  children: [
                    _summaryRow('Subtotal', subtotal),
                    _summaryRow('Pajak (11%)', tax),
                    if (discount > 0) _summaryRow('Diskon', -discount, isDiscount: true),
                    const Divider(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Total', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        Text(Helpers.formatCurrency(total), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.primary)),
                      ],
                    ),
                  ],
                ),
              ),
              
              // Notes
              if (_order!['notes'] != null && _order!['notes'].toString().isNotEmpty) ...[
                const SizedBox(height: 24),
                _sectionTitle('Catatan'),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                  child: Text(_order!['notes'], style: const TextStyle(color: AppColors.textSecondary)),
                ),
              ],
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
  );

  Widget _infoRow(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: AppColors.textSecondary)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w500)),
      ],
    ),
  );

  Widget _summaryRow(String label, double amount, {bool isDiscount = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: AppColors.textSecondary)),
        Text(isDiscount ? '-${Helpers.formatCurrency(amount.abs())}' : Helpers.formatCurrency(amount), style: TextStyle(color: isDiscount ? AppColors.secondary : null)),
      ],
    ),
  );

  IconData _getStatusIcon(String status) {
    switch (status) {
      case 'pending': return Icons.hourglass_empty;
      case 'processing': return Icons.sync;
      case 'ready': return Icons.check_circle_outline;
      case 'completed': return Icons.check_circle;
      case 'cancelled': return Icons.cancel;
      default: return Icons.receipt_long;
    }
  }

  String _getStatusDescription(String status) {
    switch (status) {
      case 'pending': return 'Menunggu konfirmasi dari toko';
      case 'processing': return 'Pesanan sedang disiapkan';
      case 'ready': return 'Pesanan siap diambil di toko';
      case 'completed': return 'Pesanan telah selesai';
      case 'cancelled': return 'Pesanan dibatalkan';
      default: return '';
    }
  }
}
