import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../main_screen.dart';

class OrderSuccessScreen extends StatelessWidget {
  final Map<String, dynamic>? orderData;
  final String paymentMethod;
  
  const OrderSuccessScreen({super.key, this.orderData, required this.paymentMethod});

  @override
  Widget build(BuildContext context) {
    final invoiceNumber = orderData?['invoice_number'] ?? 'INV-XXXXXX';
    final total = double.tryParse(orderData?['total']?.toString() ?? '0') ?? 0;
    final pointsEarned = int.tryParse(orderData?['points_earned']?.toString() ?? '0') ?? 0;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const SizedBox(height: 40),
              Container(
                width: 100, height: 100,
                decoration: BoxDecoration(color: AppColors.secondary.withOpacity(0.1), shape: BoxShape.circle),
                child: const Icon(Icons.check_circle, size: 60, color: AppColors.secondary),
              ),
              const SizedBox(height: 24),
              const Text('Pesanan Berhasil!', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text(
                paymentMethod == 'qris' ? 'Silakan scan QRIS untuk menyelesaikan pembayaran' : 'Pesanan Anda sedang diproses',
                style: const TextStyle(color: AppColors.textSecondary), textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),

              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(16)),
                child: Column(
                  children: [
                    const Text('Nomor Pesanan', style: TextStyle(color: AppColors.textSecondary)),
                    const SizedBox(height: 8),
                    Text(invoiceNumber, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, letterSpacing: 1)),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              if (paymentMethod == 'qris') ...[
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
                  child: Column(
                    children: [
                      const Text('Scan QRIS untuk Pembayaran', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
                        child: QrImageView(data: 'ALMAHYRA-MART|$invoiceNumber|$total', version: QrVersions.auto, size: 200),
                      ),
                      const SizedBox(height: 16),
                      Text('Total: ${Helpers.formatCurrency(total)}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.primary)),
                      const SizedBox(height: 8),
                      const Text('Gunakan e-wallet atau mobile banking\nuntuk scan kode QR', style: TextStyle(color: AppColors.textSecondary, fontSize: 13), textAlign: TextAlign.center),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
              ],

              if (paymentMethod == 'cash') ...[
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(16)),
                  child: Column(
                    children: [
                      const Icon(Icons.payments_outlined, size: 40, color: AppColors.primary),
                      const SizedBox(height: 12),
                      const Text('Bayar di Tempat', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      const SizedBox(height: 8),
                      Text('Total: ${Helpers.formatCurrency(total)}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.primary)),
                      const SizedBox(height: 8),
                      const Text('Siapkan uang tunai saat mengambil pesanan', style: TextStyle(color: AppColors.textSecondary, fontSize: 13), textAlign: TextAlign.center),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
              ],

              if (pointsEarned > 0)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: AppColors.accent.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.stars, color: AppColors.accent),
                      const SizedBox(width: 8),
                      Text('+$pointsEarned Poin', style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.bold, fontSize: 16)),
                    ],
                  ),
                ),
              const SizedBox(height: 24),

              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: const Color(0xFFFEF3C7), borderRadius: BorderRadius.circular(12)),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline, color: AppColors.accent),
                    SizedBox(width: 12),
                    Expanded(child: Text('Anda akan menerima notifikasi saat pesanan siap diambil', style: TextStyle(fontSize: 13))),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const MainScreen()), (r) => false),
                  child: const Text('Kembali ke Beranda'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
