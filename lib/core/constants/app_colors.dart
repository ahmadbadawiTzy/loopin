import 'package:flutter/material.dart';

/// Design tokens warna Loopin berdasarkan acuan Wireframe LOOPIN.html
class AppColors {
  const AppColors._();

  // Primary Pink Identity (Pink Dominant, Cute & Premium)
  static const Color primary = Color(0xFFFF82AC); // Primary Pink
  static const Color primaryDeep = Color(0xFFC94F87); // Deep Pink
  static const Color primarySoft = Color(0xFFFCE7F0); // Soft Pink
  static const Color primaryLight = primarySoft; // Light Pink alias
  static const Color primaryHover = Color(0xFFD66997);

  // Background & Surfaces
  static const Color background = Color(0xFFFFF8F6); // Pale Pink Background
  static const Color surface = Color(0xFFFFFFFF); // White Surface
  static const Color surfaceVariant = Color(0xFFFFF0F6); // Soft Pink Surface
  static const Color surfaceSecondary = Color(0xFFFDF2F7);

  // Typography Tokens
  static const Color textPrimary = Color(0xFF262323); // Main Charcoal-Violet
  static const Color textSecondary = Color(
    0xFF776B75,
  ); // Secondary Muted Violet
  static const Color textMuted = Color(0xFFA398A2); // Subtle Muted
  static const Color textOnPrimary = Color(0xFFFFFFFF);
  static const Color textOnSoft = Color(0xFF94295D);

  // Borders & Dividers
  static const Color border = Color(0xFFEEE5E1); // Border Token
  static const Color borderDark = Color(0xFFD9BDCB);
  static const Color borderMedium = Color(0xFFF0DCE5);
  static const Color borderLight = Color(0xFFF7EBF1);
  static const Color borderSubtle = Color(0xFFFAF0F4);

  // Notes & Attention (Friendly Warning Banner)
  static const Color notesBg = Color(0xFFFFF8ED);
  static const Color notesBorder = Color(0xFFF6D8A8);
  static const Color notesText = Color(0xFF8A5B1A);

  // Role Badges
  static const Color tagVisitor = Color(0xFF776B75);
  static const Color tagBuyer = Color(0xFF4A89DC);
  static const Color tagSeller = Color(0xFFE879A9);
  static const Color tagAdmin = Color(0xFF9A4EAE);

  // Status Badges
  static const Color statusAvailable = Color(0xFF3D9272);
  static const Color statusSold = Color(0xFF8B818A);
  static const Color statusHidden = Color(0xFFD69A42);

  // Moderation Badges
  static const Color modPending = Color(0xFFD69A42);
  static const Color modApproved = Color(0xFF3D9272);
  static const Color modRejected = Color(0xFFD95C70);
  static const Color modSuspended = Color(0xFFB73B4D);

  // Condition Badges
  static const Color conditionLikeNew = Color(0xFF3D82AE);
  static const Color conditionGood = Color(0xFF3D9272);
  static const Color conditionFair = Color(0xFFD69A42);

  // State Feedback
  static const Color error = Color(0xFFD95C70);
  static const Color success = Color(0xFF3D9272);
  static const Color warning = Color(0xFFD69A42);
  static const Color info = Color(0xFF4A89DC);

  // WhatsApp Brand
  static const Color whatsapp = Color(0xFF25D366);
  static const Color whatsappDark = Color(0xFF128C7E);

  // Aliases for compatibility
  static const Color cardBorder = border;
  static const Color badgePendingBg = Color(0xFFFFF2DF);
  static const Color badgePendingText = Color(0xFFBF7A1B);
  static const Color badgeActiveBg = Color(0xFFE9F7F1);
  static const Color badgeActiveText = Color(0xFF2E7B5C);
}
