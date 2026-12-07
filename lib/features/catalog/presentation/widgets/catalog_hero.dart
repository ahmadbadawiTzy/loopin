import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';

class CatalogHero extends StatelessWidget {
  const CatalogHero({super.key, required this.onExplore});

  final VoidCallback onExplore;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 640;
        final fonts = Theme.of(context).textTheme;
        return DecoratedBox(
          decoration: BoxDecoration(
            color: const Color(0xFFF8E6E1),
            borderRadius: BorderRadius.circular(28),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: Stack(
              children: [
                PositionedDirectional(
                  top: -74,
                  end: wide ? 46 : -58,
                  child: const _HeroAccent(170, Color(0xFFFFB6CA)),
                ),
                const PositionedDirectional(
                  bottom: -38,
                  end: -22,
                  child: _HeroAccent(84, Color(0xFFB5D458)),
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: double.infinity,
                    minHeight: 175,
                  ),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: wide ? 36 : 18,
                      vertical: wide ? 24 : 10,
                    ),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      heightFactor: 1,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 430),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'PRELOVED FINDS, NEW STORIES',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.1,
                                color: Color(0xFF7E5043),
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text.rich(
                              const TextSpan(
                                text: 'Good things\ngo ',
                                children: [
                                  TextSpan(
                                    text: 'round.',
                                    style: TextStyle(
                                      color: AppColors.primaryDeep,
                                    ),
                                  ),
                                ],
                              ),
                              style: fonts.headlineLarge?.copyWith(
                                color: AppColors.textPrimary,
                                fontSize: wide ? 42 : 30,
                                height: 1.04,
                                letterSpacing: -1.2,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Temukan barang preloved dan biarkan barang baik berputar lagi.',
                              style: TextStyle(fontSize: 13, height: 1.2),
                            ),
                            const SizedBox(height: 4),
                            FilledButton.icon(
                              onPressed: onExplore,
                              label: const Text('Jelajahi produk'),
                              icon: const Icon(Icons.arrow_outward, size: 16),
                              iconAlignment: IconAlignment.end,
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: AppColors.textPrimary,
                                shape: const StadiumBorder(),
                                minimumSize: const Size(0, 40),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _HeroAccent extends StatelessWidget {
  const _HeroAccent(this.size, this.color);

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: DecoratedBox(
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    ),
  );
}
