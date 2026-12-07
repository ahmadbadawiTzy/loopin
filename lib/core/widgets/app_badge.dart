import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_constants.dart';
import '../constants/app_sizes.dart';
import '../constants/app_strings.dart';

enum AppBadgeType { condition, availability, moderation, role, order }

/// Badge status terstandar Loopin
class AppBadge extends StatelessWidget {
  final String? code;
  final AppBadgeType? type;
  final String? label;
  final Color? backgroundColor;
  final Color? textColor;

  const AppBadge({
    super.key,
    this.code,
    this.type,
    this.label,
    this.backgroundColor,
    this.textColor,
  });

  const AppBadge.custom({
    super.key,
    required this.label,
    this.backgroundColor,
    this.textColor,
  }) : code = null,
       type = null;

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;
    String text;

    if (label != null) {
      bg = backgroundColor ?? AppColors.borderSubtle;
      fg = textColor ?? AppColors.textPrimary;
      text = label!;
    } else {
      switch (type ?? AppBadgeType.role) {
        case AppBadgeType.condition:
          switch (code) {
            case 'like_new':
              bg = AppColors.conditionLikeNew.withValues(alpha: 0.15);
              fg = AppColors.conditionLikeNew;
              text = AppStrings.conditionLikeNew;
            case 'good':
              bg = AppColors.conditionGood.withValues(alpha: 0.15);
              fg = AppColors.conditionGood;
              text = AppStrings.conditionGood;
            case 'fair':
              bg = AppColors.conditionFair.withValues(alpha: 0.15);
              fg = AppColors.conditionFair;
              text = AppStrings.conditionFair;
            default:
              bg = AppColors.borderSubtle;
              fg = AppColors.textPrimary;
              text = code ?? '';
          }
        case AppBadgeType.availability:
          switch (code) {
            case AppConstants.statusAvailable:
              bg = AppColors.statusAvailable.withValues(alpha: 0.15);
              fg = AppColors.statusAvailable;
              text = AppStrings.statusAvailableLabel;
            case AppConstants.statusSold:
              bg = AppColors.statusSold.withValues(alpha: 0.15);
              fg = AppColors.statusSold;
              text = AppStrings.statusSoldLabel;
            case AppConstants.statusHidden:
              bg = AppColors.statusHidden.withValues(alpha: 0.15);
              fg = AppColors.statusHidden;
              text = AppStrings.statusHiddenLabel;
            default:
              bg = AppColors.borderSubtle;
              fg = AppColors.textPrimary;
              text = code ?? '';
          }
        case AppBadgeType.moderation:
          switch (code) {
            case AppConstants.modPending:
              bg = AppColors.modPending.withValues(alpha: 0.15);
              fg = AppColors.modPending;
              text = AppStrings.modPendingLabel;
            case AppConstants.modApproved:
              bg = AppColors.modApproved.withValues(alpha: 0.15);
              fg = AppColors.modApproved;
              text = AppStrings.modApprovedLabel;
            case AppConstants.modRejected:
              bg = AppColors.modRejected.withValues(alpha: 0.15);
              fg = AppColors.modRejected;
              text = AppStrings.modRejectedLabel;
            case AppConstants.modSuspended:
              bg = AppColors.modSuspended.withValues(alpha: 0.15);
              fg = AppColors.modSuspended;
              text = AppStrings.modSuspendedLabel;
            default:
              bg = AppColors.borderSubtle;
              fg = AppColors.textPrimary;
              text = code ?? '';
          }
        case AppBadgeType.role:
          switch (code) {
            case AppConstants.roleAdmin:
              bg = AppColors.tagAdmin.withValues(alpha: 0.15);
              fg = AppColors.tagAdmin;
              text = 'ADMIN';
            default:
              bg = AppColors.tagBuyer.withValues(alpha: 0.15);
              fg = AppColors.tagBuyer;
              text = 'USER';
          }
        case AppBadgeType.order:
          switch (code) {
            case AppConstants.orderWaitingPayment:
            case 'pending_payment':
            case 'payment_rejected':
            case 'pending_confirmation':
              bg = AppColors.warning.withValues(alpha: 0.15);
              fg = AppColors.warning;
              text = 'Menunggu Pembayaran';
            case AppConstants.orderWaitingConfirmation:
            case 'payment_verification':
              bg = AppColors.info.withValues(alpha: 0.15);
              fg = AppColors.info;
              text = 'Menunggu Konfirmasi';
            case AppConstants.orderProcessing:
            case 'paid':
            case 'confirmed':
            case 'ready_for_pickup':
              bg = AppColors.primary.withValues(alpha: 0.15);
              fg = AppColors.primaryDeep;
              text = 'Diproses Penjual';
            case AppConstants.orderShipped:
            case 'delivered':
              bg = AppColors.primary.withValues(alpha: 0.15);
              fg = AppColors.primaryDeep;
              text = 'Dikirim';
            case AppConstants.orderCompleted:
              bg = AppColors.success.withValues(alpha: 0.15);
              fg = AppColors.success;
              text = 'Selesai';
            case AppConstants.orderDisputed:
            case 'refund_pending':
              bg = AppColors.error.withValues(alpha: 0.15);
              fg = AppColors.error;
              text = 'Bermasalah';
            case AppConstants.orderCancelled:
            case 'payment_expired':
            case 'rejected':
            case 'refunded':
              bg = AppColors.statusSold.withValues(alpha: 0.15);
              fg = AppColors.statusSold;
              text = 'Dibatalkan';
            default:
              bg = AppColors.borderSubtle;
              fg = AppColors.textPrimary;
              text = code ?? '';
          }
      }
    }

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSizes.s8,
        vertical: AppSizes.s4,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppSizes.radiusFull),
        border: Border.all(color: fg.withValues(alpha: 0.25), width: 0.8),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: fg,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}
