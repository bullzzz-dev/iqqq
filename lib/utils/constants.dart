import 'package:flutter/material.dart';

class AppColors {
  static const Color primary = Color(0xFF2563EB);
  static const Color primaryLight = Color(0xFFDBEAFE);
  static const Color secondary = Color(0xFF10B981);
  static const Color accent = Color(0xFFF59E0B);
  static const Color danger = Color(0xFFEF4444);
  static const Color background = Color(0xFFF8FAFC);
  static const Color card = Colors.white;
  static const Color textPrimary = Color(0xFF1E293B);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color textMuted = Color(0xFF94A3B8);
  static const Color border = Color(0xFFE2E8F0);
}

class AppStyles {
  static const TextStyle priceSmall = TextStyle(
    color: AppColors.primary,
    fontWeight: FontWeight.bold,
    fontSize: 14,
  );
  
  static const TextStyle priceLarge = TextStyle(
    color: AppColors.primary,
    fontWeight: FontWeight.bold,
    fontSize: 20,
  );
  
  static const TextStyle priceOld = TextStyle(
    color: AppColors.textMuted,
    fontSize: 12,
    decoration: TextDecoration.lineThrough,
  );
  
  static const TextStyle heading1 = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.bold,
    color: AppColors.textPrimary,
  );
  
  static const TextStyle heading2 = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.bold,
    color: AppColors.textPrimary,
  );
  
  static const TextStyle body = TextStyle(
    fontSize: 14,
    color: AppColors.textSecondary,
  );
}

class AppConfig {
  static const String baseUrl = 'http://10.0.2.2/minimarket/api';
  static const String imageUrl = 'http://10.0.2.2/minimarket/uploads/products/';
  static const String baseImageUrl = 'http://10.0.2.2/minimarket/';
}

class AppStrings {
  static const String appName = 'ALMAHYRA MART';
  static const String tagline = 'Belanja Praktis, Ambil Sendiri!';
}
