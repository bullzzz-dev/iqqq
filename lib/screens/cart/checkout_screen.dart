import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/cart_provider.dart';
import '../../providers/auth_provider.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../orders/order_success_screen.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  String _paymentMethod = 'cash';
  final _promoCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  String? _promoCode;
  double _promoDiscount = 0;
  bool _isValidatingPromo = false;
  bool _isProcessing = false;

  @override
  void dispose() {
    _promoCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _validatePromo() async {
    final code = _promoCtrl.text.trim();
    if (code.isEmpty) return;

    setState(() => _isValidatingPromo = true);
    
    final cart = Provider.of<CartProvider>(context, listen: false);
    final result = await cart.validatePromo(code);
    
    setState(() => _isValidatingPromo = false);

    if (!mounted) return;

    if (result['success'] == true && result['promo'] != null) {
      final promo = result['promo'];
      final minPurchase = double.tryParse(promo['min_purchase']?.toString() ?? '0') ?? 0;
      
      if (cart.subtotal < minPurchase) {
        Helpers.showToast(context, 'Minimal belanja ${Helpers.formatCurrency(minPurchase)}', isError: true);
        return;
      }

      double discount = 0;
      if (promo['type'] == 'percentage') {
        discount = cart.subtotal * (double.tryParse(promo['value']?.toString() ?? '0') ?? 0) / 100;
        final maxDiscount = double.tryParse(promo['max_discount']?.toString() ?? '0') ?? 0;
        if (maxDiscount > 0 && discount > maxDiscount) discount = maxDiscount;
      } else {
        discount = double.tryParse(promo['value']?.toString() ?? '0') ?? 0;
      }

      setState(() {
        _promoCode = code;
        _promoDiscount = discount;
      });
      Helpers.showToast(context, 'Promo berhasil diterapkan!');
    } else {
      Helpers.showToast(context, result['message'] ?? 'Kode promo tidak valid', isError: true);
    }
  }

  Future<void> _processCheckout() async {
    setState(() => _isProcessing = true);
    
    final cart = Provider.of<CartProvider>(context, listen: false);
    final result = await cart.checkout(
      _paymentMethod,
      promoCode: _promoCode,
      notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
    );

    setState(() => _isProcessing = false);

    if (!mounted) return;

    if (result['success'] == true) {
      Provider.of<AuthProvider>(context, listen: false).refreshProfile();
      
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => OrderSuccessScreen(
            orderData: result['data'] ?? result['order'],
            paymentMethod: _paymentMethod,
          ),
        ),
        (route) => route.isFirst,
      );
    } else {
      Helpers.showToast(context, result['message'] ?? 'Checkout gagal', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: Consumer<CartProvider>(
        builder: (context, cart, _) {
          final grandTotal = cart.total - _promoDiscount;
          
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Order Type Info
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD1FAE5),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(color: AppColors.secondary, borderRadius: BorderRadius.circular(10)),
                        child: const Icon(Icons.store, color: Colors.white),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Ambil di Toko', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                            SizedBox(height: 4),
                            Text('Pesanan akan disiapkan untuk diambil sendiri', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Order Summary
                const Text('Ringkasan Pesanan', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                  child: Column(
                    children: [
                      ...cart.items.map((item) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          children: [
                            Expanded(child: Text('${item['product_name']} x${item['quantity']}', style: const TextStyle(fontSize: 14))),
                            Text(Helpers.formatCurrency((double.tryParse(item['price']?.toString() ?? '0') ?? 0) * (int.tryParse(item['quantity']?.toString() ?? '1') ?? 1))),
                          ],
                        ),
                      )),
                      const Divider(),
                      _summaryRow('Subtotal', cart.subtotal),
                      _summaryRow('Pajak (11%)', cart.tax),
                      if (_promoDiscount > 0) _summaryRow('Diskon Promo', -_promoDiscount, isDiscount: true),
                      const Divider(),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Total', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                          Text(Helpers.formatCurrency(grandTotal), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.primary)),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Promo Code
                const Text('Kode Promo', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _promoCtrl,
                        textCapitalization: TextCapitalization.characters,
                        decoration: InputDecoration(
                          hintText: 'Masukkan kode promo',
                          suffixIcon: _promoCode != null
                              ? IconButton(
                                  icon: const Icon(Icons.close, color: AppColors.danger),
                                  onPressed: () {
                                    setState(() {
                                      _promoCode = null;
                                      _promoDiscount = 0;
                                      _promoCtrl.clear();
                                    });
                                  },
                                )
                              : null,
                        ),
                        enabled: _promoCode == null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton(
                      onPressed: _promoCode != null || _isValidatingPromo ? null : _validatePromo,
                      style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16)),
                      child: _isValidatingPromo
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : Text(_promoCode != null ? 'Applied' : 'Pakai'),
                    ),
                  ],
                ),
                if (_promoCode != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text('Hemat ${Helpers.formatCurrency(_promoDiscount)}', style: const TextStyle(color: AppColors.secondary, fontWeight: FontWeight.w500)),
                  ),
                const SizedBox(height: 24),

                // Payment Method
                const Text('Metode Pembayaran', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                _paymentOption('cash', 'Bayar di Tempat', 'Bayar tunai saat mengambil pesanan', Icons.payments_outlined),
                const SizedBox(height: 12),
                _paymentOption('qris', 'QRIS', 'Scan QR untuk pembayaran digital', Icons.qr_code_2),
                const SizedBox(height: 24),

                // Notes
                const Text('Catatan (Opsional)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                TextField(
                  controller: _notesCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(hintText: 'Tambahkan catatan untuk pesanan...'),
                ),
                const SizedBox(height: 100),
              ],
            ),
          );
        },
      ),
      bottomNavigationBar: Consumer<CartProvider>(
        builder: (context, cart, _) {
          final grandTotal = cart.total - _promoDiscount;
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -5))],
            ),
            child: SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Total Pembayaran', style: TextStyle(fontSize: 16)),
                      Text(Helpers.formatCurrency(grandTotal), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.primary)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _isProcessing ? null : _processCheckout,
                      child: _isProcessing
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : Text(_paymentMethod == 'qris' ? 'Bayar dengan QRIS' : 'Pesan Sekarang'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _summaryRow(String label, double amount, {bool isDiscount = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppColors.textSecondary)),
          Text(
            isDiscount ? '-${Helpers.formatCurrency(amount.abs())}' : Helpers.formatCurrency(amount),
            style: TextStyle(color: isDiscount ? AppColors.secondary : AppColors.textPrimary),
          ),
        ],
      ),
    );
  }

  Widget _paymentOption(String value, String title, String subtitle, IconData icon) {
    final isSelected = _paymentMethod == value;
    return GestureDetector(
      onTap: () => setState(() => _paymentMethod = value),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryLight : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isSelected ? AppColors.primary : AppColors.border, width: isSelected ? 2 : 1),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.primary : AppColors.background,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: isSelected ? Colors.white : AppColors.textSecondary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(fontWeight: FontWeight.bold, color: isSelected ? AppColors.primary : AppColors.textPrimary)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                ],
              ),
            ),
            Radio<String>(
              value: value,
              groupValue: _paymentMethod,
              onChanged: (v) => setState(() => _paymentMethod = v!),
              activeColor: AppColors.primary,
            ),
          ],
        ),
      ),
    );
  }
}
