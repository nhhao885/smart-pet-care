import 'package:flutter/material.dart';

/// Hằng số màu sắc toàn ứng dụng
/// Hỗ trợ cả Light Mode và Dark Mode
class AppColors {
  // ── Brand Colors ──────────────────────────────────────────────────────────
  static const Color primary = Color(0xFFFF9F43);    // Cam ấm
  static const Color secondary = Color(0xFF55EFC4);  // Xanh mint
  static const Color accent = Color(0xFF74B9FF);     // Xanh dương nhẹ

  // ── Background ────────────────────────────────────────────────────────────
  static const Color background = Color(0xFFFFF8F0);        // Kem nhẹ (light)
  static const Color backgroundDark = Color(0xFF1A1A2E);    // Tím đen (dark)
  static const Color surfaceDark = Color(0xFF16213E);       // Bề mặt dark
  static const Color cardDark = Color(0xFF0F3460);          // Card dark

  // ── Text Colors ───────────────────────────────────────────────────────────
  static const Color textPrimary = Color(0xFF2D3436);
  static const Color textSecondary = Color(0xFF636E72);
  static const Color textPrimaryDark = Color(0xFFF1F2F6);
  static const Color textSecondaryDark = Color(0xFFB2BEC3);

  // ── Status Colors ─────────────────────────────────────────────────────────
  static const Color error = Color(0xFFFF7675);
  static const Color success = Color(0xFF00B894);
  static const Color warning = Color(0xFFFDCB6E);
  static const Color info = Color(0xFF74B9FF);

  // ── Gradient Presets ──────────────────────────────────────────────────────
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFFFF9F43), Color(0xFFFFD89B)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient secondaryGradient = LinearGradient(
    colors: [Color(0xFF55EFC4), Color(0xFF00B894)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient accentGradient = LinearGradient(
    colors: [Color(0xFF74B9FF), Color(0xFF0984E3)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
