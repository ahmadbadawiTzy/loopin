import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/responsive_layout.dart';
import '../../../core/widgets/loopin_brand.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key, required this.onComplete});

  final Future<void> Function() onComplete;

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  static const _slides = [
    (
      Icons.search_rounded,
      'Temukan fashion preloved',
      'Cari pakaian dan aksesori sesuai kategori, ukuran, dan harga.',
    ),
    (
      Icons.favorite_border_rounded,
      'Simpan yang kamu suka',
      'Tambahkan temuan ke Wishlist agar mudah ditemukan kembali setelah masuk.',
    ),
    (
      Icons.add_box_outlined,
      'Beri pakaian kesempatan baru',
      'Unggah foto dan detail produk untuk mulai menjual setelah masuk.',
    ),
  ];

  final _controller = PageController();
  int _index = 0;
  bool _finishing = false;

  bool get _isLast => _index == _slides.length - 1;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _next() {
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.jumpToPage(_index + 1);
    } else {
      _controller.nextPage(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _finish() async {
    if (_finishing) return;
    setState(() => _finishing = true);
    try {
      await widget.onComplete();
    } finally {
      if (mounted) setState(() => _finishing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: ResponsiveContainer(
          maxWidth: 520,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const LoopinLogo(width: 104),
                    Visibility(
                      visible: !_isLast,
                      maintainSize: true,
                      maintainState: true,
                      maintainAnimation: true,
                      child: TextButton(
                        onPressed: _finishing ? null : _finish,
                        child: const Text('Lewati'),
                      ),
                    ),
                  ],
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _controller,
                    onPageChanged: (index) => setState(() => _index = index),
                    itemCount: _slides.length,
                    itemBuilder: (context, index) {
                      final (icon, title, description) = _slides[index];
                      return LayoutBuilder(
                        builder: (context, constraints) {
                          return SingleChildScrollView(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                minHeight: (constraints.maxHeight - 24).clamp(
                                  0.0,
                                  double.infinity,
                                ),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: AppColors.primarySoft,
                                      borderRadius: BorderRadius.circular(24),
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.all(20),
                                      child: Icon(
                                        icon,
                                        color: AppColors.textOnSoft,
                                        size: 40,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 24),
                                  Text(
                                    title,
                                    style: theme.textTheme.headlineLarge
                                        ?.copyWith(fontWeight: FontWeight.w800),
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    description,
                                    style: theme.textTheme.bodyLarge?.copyWith(
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Semantics(
                    label: 'Halaman ${_index + 1} dari ${_slides.length}',
                    liveRegion: true,
                    excludeSemantics: true,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      spacing: 8,
                      children: [
                        for (var index = 0; index < _slides.length; index++)
                          Container(
                            width: index == _index ? 20 : 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: index == _index
                                  ? AppColors.textOnSoft
                                  : AppColors.borderDark,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                FilledButton(
                  onPressed: _finishing ? null : (_isLast ? _finish : _next),
                  child: Text(_isLast ? 'Mulai' : 'Lanjut'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
