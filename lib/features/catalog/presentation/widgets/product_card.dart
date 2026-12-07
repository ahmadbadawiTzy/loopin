import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/app_badge.dart';
import '../../models/product.dart';

/// Product preview shared by catalog and Wishlist.
class ProductCard extends StatelessWidget {
  final Product product;
  final VoidCallback? onTap;
  final Widget? wishlistAction;

  const ProductCard({
    super.key,
    required this.product,
    this.onTap,
    this.wishlistAction,
  });

  static SliverGridDelegate gridDelegate(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final scale = (scaler.scale(14) / 14).clamp(1.0, double.infinity);
    return SliverGridDelegateWithMaxCrossAxisExtent(
      maxCrossAxisExtent: 270 * scale,
      childAspectRatio: .62 / (1 + (scale - 1) * .45),
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
    );
  }

  @override
  Widget build(BuildContext context) {
    final imageUrl = product.primaryImageUrl;

    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Thumbnail Foto Produk dengan Hero Animation
            Flexible(
              child: AspectRatio(
                aspectRatio: 1.0,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Container(
                      decoration: const BoxDecoration(
                        color: AppColors.surfaceVariant,
                      ),
                      child: imageUrl != null && imageUrl.isNotEmpty
                          ? LayoutBuilder(
                              builder: (context, constraints) {
                                final width = constraints.maxWidth;
                                final pixelRatio =
                                    MediaQuery.devicePixelRatioOf(context);
                                return CachedNetworkImage(
                                  memCacheWidth: width.isFinite && width > 0
                                      ? (width * pixelRatio).ceil()
                                      : null,
                                  imageUrl: imageUrl,
                                  fit: BoxFit.cover,
                                  placeholder: (context, url) => const Center(
                                    child: SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(
                                              AppColors.primary,
                                            ),
                                      ),
                                    ),
                                  ),
                                  errorWidget: (context, url, error) =>
                                      const Center(
                                        child: Icon(
                                          Icons.image_not_supported_outlined,
                                          size: 36,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                );
                              },
                            )
                          : const Center(
                              child: Icon(
                                Icons.image_not_supported_outlined,
                                size: 36,
                                color: AppColors.primary,
                              ),
                            ),
                    ),
                    if (wishlistAction != null)
                      Positioned(top: 4, right: 4, child: wishlistAction!),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 9),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (product.categoryName.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 3),
                      child: Text(
                        product.categoryName.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  // Judul Produk
                  Text(
                    product.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 4),

                  // Harga (Deep Pink Highlight)
                  Text(
                    CurrencyFormatter.format(product.price),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      color: AppColors.textPrimary,
                    ),
                  ),

                  const SizedBox(height: 4),
                  // Badge Kondisi & Ukuran (Cute Rounded Pills)
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      AppBadge(
                        code: product.condition,
                        type: AppBadgeType.condition,
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceVariant,
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(
                            color: AppColors.border,
                            width: 0.8,
                          ),
                        ),
                        child: Text(
                          product.size.toUpperCase(),
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryDeep,
                          ),
                        ),
                      ),
                    ],
                  ),

                  if (!product.isAvailable)
                    Text(
                      product.isSold ? 'Terjual' : 'Tidak tersedia',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),

                  // Info Penjual & Kota
                  if (product.sellerCity != null &&
                      product.sellerCity!.isNotEmpty)
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 12,
                          color: AppColors.textMuted,
                        ),
                        const SizedBox(width: 2),
                        Expanded(
                          child: Text(
                            product.sellerCity!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
