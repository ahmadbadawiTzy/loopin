import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/loopin_brand.dart';
import '../../../core/widgets/responsive_layout.dart';
import '../data/blocked_users_store.dart';
import '../providers/blocked_users_provider.dart';

class BlockedSellersPage extends ConsumerStatefulWidget {
  const BlockedSellersPage({super.key});

  @override
  ConsumerState<BlockedSellersPage> createState() => _BlockedSellersPageState();
}

class _BlockedSellersPageState extends ConsumerState<BlockedSellersPage> {
  final Set<String> _unblockingIds = <String>{};

  Future<void> _handleUnblock(BlockedSeller seller) async {
    if (_unblockingIds.contains(seller.sellerId)) return;

    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: Icon(Icons.lock_open_rounded, color: colors.primary, size: 28),
        title: const Text('Buka Blokir Penjual?'),
        content: Text(
          'Produk dari ${seller.sellerName} akan kembali tampil di katalog, pencarian, dan wishlist Anda.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text(AppStrings.cancel),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            icon: const Icon(Icons.lock_open_rounded, size: 18),
            label: const Text('Buka Blokir'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _unblockingIds.add(seller.sellerId));
    try {
      await ref
          .read(blockedUsersProvider.notifier)
          .unblockSeller(seller.sellerId);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Blokir untuk ${seller.sellerName} telah dibuka.'),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Gagal membuka blokir penjual. Silakan coba lagi.'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
    } finally {
      if (mounted) {
        setState(() => _unblockingIds.remove(seller.sellerId));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final blocked = ref.watch(blockedUsersProvider);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: LoopinAppBar(title: const Text('Penjual yang Diblokir')),
      body: SafeArea(
        child: ResponsiveContainer(
          child: ListView(
            padding: const EdgeInsets.all(AppSizes.s16),
            children: [
              _BlockedHeaderCard(count: blocked.length),
              const SizedBox(height: AppSizes.s20),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                child: blocked.isEmpty
                    ? const _BlockedEmptyState(key: ValueKey('empty'))
                    : Column(
                        key: ValueKey('list_${blocked.length}'),
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Daftar Penjual',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: colors.onSurface,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSizes.s10,
                                  vertical: AppSizes.s4,
                                ),
                                decoration: BoxDecoration(
                                  color: colors.primaryContainer,
                                  borderRadius: BorderRadius.circular(
                                    AppSizes.radiusFull,
                                  ),
                                ),
                                child: Text(
                                  '${blocked.length} Diblokir',
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: colors.onPrimaryContainer,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSizes.s12),
                          for (var i = 0; i < blocked.length; i++) ...[
                            _BlockedSellerCard(
                              seller: blocked[i],
                              isUnblocking: _unblockingIds.contains(
                                blocked[i].sellerId,
                              ),
                              onUnblock: () => _handleUnblock(blocked[i]),
                            ),
                            if (i < blocked.length - 1)
                              const SizedBox(height: AppSizes.s12),
                          ],
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BlockedHeaderCard extends StatelessWidget {
  final int count;

  const _BlockedHeaderCard({required this.count});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    // M3 Expressive: outer radius 20dp, inner icon radius 12dp (nested ratio)
    return Container(
      padding: const EdgeInsets.all(AppSizes.s16),
      decoration: BoxDecoration(
        color: isDark ? colors.surfaceContainerHigh : AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? colors.outlineVariant : AppColors.borderLight,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: colors.primaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.visibility_off_rounded,
              color: colors.onPrimaryContainer,
              size: 22,
            ),
          ),
          const SizedBox(width: AppSizes.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Kontrol Konten Penjual',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colors.onSurface,
                  ),
                ),
                const SizedBox(height: AppSizes.s4),
                Text(
                  count == 0
                      ? 'Produk dari penjual yang Anda blokir tidak akan muncul di katalog, pencarian, maupun wishlist.'
                      : 'Saat ini $count penjual disembunyikan dari katalog, pencarian, wishlist, dan tautan produk.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BlockedSellerCard extends StatelessWidget {
  final BlockedSeller seller;
  final bool isUnblocking;
  final VoidCallback onUnblock;

  const _BlockedSellerCard({
    required this.seller,
    required this.isUnblocking,
    required this.onUnblock,
  });

  String _initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  String _formatDate(DateTime date) {
    if (date.millisecondsSinceEpoch <= 0) return 'Tanggal tidak tersedia';
    return 'Diblokir ${DateFormat('d MMM yyyy').format(date)}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.s16),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isCompact = constraints.maxWidth < 340;
            final identityRow = Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: colors.primaryContainer,
                  child: Text(
                    _initials(seller.sellerName),
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: colors.onPrimaryContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: AppSizes.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        seller.sellerName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: colors.onSurface,
                        ),
                      ),
                      const SizedBox(height: AppSizes.s4),
                      Text(
                        _formatDate(seller.blockedAt),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AppSizes.s6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSizes.s8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: colors.errorContainer,
                          borderRadius: BorderRadius.circular(
                            AppSizes.radiusFull,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.person_off_rounded,
                              size: 14,
                              color: colors.onErrorContainer,
                            ),
                            const SizedBox(width: AppSizes.s4),
                            Text(
                              'Diblokir',
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: colors.onErrorContainer,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );

            final actionButton = FilledButton.tonalIcon(
              onPressed: isUnblocking ? null : onUnblock,
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 40),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSizes.s14,
                  vertical: AppSizes.s8,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSizes.radiusFull),
                ),
              ),
              icon: isUnblocking
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.lock_open_rounded, size: 18),
              label: Text(
                isUnblocking ? 'Membuka...' : 'Buka Blokir',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            );

            if (isCompact) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  identityRow,
                  const SizedBox(height: AppSizes.s12),
                  Align(alignment: Alignment.centerRight, child: actionButton),
                ],
              );
            }

            return Row(
              children: [
                Expanded(child: identityRow),
                const SizedBox(width: AppSizes.s12),
                actionButton,
              ],
            );
          },
        ),
      ),
    );
  }
}

class _BlockedEmptyState extends StatelessWidget {
  const _BlockedEmptyState({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    // M3 Expressive: outer container radius 28dp
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSizes.s24,
        vertical: AppSizes.s32,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: colors.primaryContainer,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              Icons.verified_user_rounded,
              size: 28,
              color: colors.onPrimaryContainer,
            ),
          ),
          const SizedBox(height: AppSizes.s16),
          Text(
            'Belum Ada Penjual yang Diblokir',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: colors.onSurface,
            ),
          ),
          const SizedBox(height: AppSizes.s8),
          Text(
            'Jika menemukan penjual yang mengganggu, Anda dapat memblokirnya melalui menu opsi pada halaman Detail Pakaian.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
