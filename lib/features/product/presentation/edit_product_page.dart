import '../../../core/widgets/loopin_brand.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/responsive_layout.dart';
import '../../../core/widgets/state_views.dart';
import '../../catalog/models/product.dart';
import '../../catalog/providers/catalog_provider.dart';
import '../providers/product_provider.dart';

class EditProductPage extends ConsumerStatefulWidget {
  final String productId;

  const EditProductPage({super.key, required this.productId});

  @override
  ConsumerState<EditProductPage> createState() => _EditProductPageState();
}

class _EditProductPageState extends ConsumerState<EditProductPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _priceController;
  late final TextEditingController _descController;
  late final TextEditingController _sizeNoteController;
  late final TextEditingController _conditionNoteController;

  String? _selectedCategoryId;
  String? _selectedCategoryName;
  late String _selectedSize;
  late String _selectedCondition;
  bool _initialized = false;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController();
    _priceController = TextEditingController();
    _descController = TextEditingController();
    _sizeNoteController = TextEditingController();
    _conditionNoteController = TextEditingController();
    _selectedSize = 'm';
    _selectedCondition = 'good';
  }

  @override
  void dispose() {
    _titleController.dispose();
    _priceController.dispose();
    _descController.dispose();
    _sizeNoteController.dispose();
    _conditionNoteController.dispose();
    super.dispose();
  }

  void _initFromProduct(Product product) {
    if (_initialized) return;
    _titleController.text = product.title;
    _priceController.text = product.price.toString();
    _descController.text = product.description;
    _sizeNoteController.text = product.sizeNote ?? '';
    _conditionNoteController.text = product.conditionNote ?? '';
    _selectedCategoryId = product.categoryId;
    _selectedCategoryName = product.categoryName;
    _selectedSize = product.size;
    _selectedCondition = product.condition;
    _initialized = true;
  }

  Future<void> _handleSave(Product currentProduct) async {
    if (!_formKey.currentState!.validate()) return;

    // Tampilkan dialog konfirmasi moderasi ulang (PRD FR-PRODUCT-003, DD-03)
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Tinjau Ulang Moderasi'),
        content: const Text(AppStrings.productEditWarning),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(AppStrings.cancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.textOnPrimary,
            ),
            child: const Text('Lanjutkan & Simpan'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isSubmitting = true);

    try {
      final priceNum = int.parse(
        _priceController.text.replaceAll(RegExp(r'\D'), ''),
      );

      final updated = currentProduct.copyWith(
        title: _titleController.text.trim(),
        price: priceNum,
        description: _descController.text.trim(),
        categoryId: _selectedCategoryId,
        categoryName: _selectedCategoryName,
        size: _selectedSize,
        sizeNote: _sizeNoteController.text.trim().isEmpty
            ? null
            : _sizeNoteController.text.trim(),
        condition: _selectedCondition,
        conditionNote: _conditionNoteController.text.trim().isEmpty
            ? null
            : _conditionNoteController.text.trim(),
      );

      final controller = ref.read(productControllerProvider.notifier);
      await controller.updateProduct(updated, isContentChanged: true);

      ref.invalidate(productDetailProvider(widget.productId));

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Perubahan produk disimpan dan sedang ditinjau admin.'),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
      context.pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal menyimpan perubahan: $e'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final productAsync = ref.watch(productDetailProvider(widget.productId));
    final categoriesAsync = ref.watch(categoriesProvider);

    return Scaffold(
      appBar: LoopinAppBar(title: const Text(AppStrings.editProductTitle)),
      body: productAsync.when(
        data: (product) {
          if (product == null) {
            return const EmptyView(message: 'Produk tidak ditemukan.');
          }

          _initFromProduct(product);

          return ResponsiveContainer(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSizes.s16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Peringatan Moderasi Ulang
                    Container(
                      padding: const EdgeInsets.all(AppSizes.s12),
                      decoration: BoxDecoration(
                        color: AppColors.notesBg,
                        borderRadius: BorderRadius.circular(AppSizes.radius),
                        border: Border.all(color: AppColors.notesBorder),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.info_outline, color: AppColors.notesText),
                          SizedBox(width: AppSizes.s8),
                          Expanded(
                            child: Text(
                              'Mengubah informasi produk akan menarik produk dari katalog publik dan mengembalikan statusnya ke Menunggu Moderasi.',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.notesText,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSizes.s20),

                    // Judul Produk
                    AppTextField(
                      controller: _titleController,
                      label: AppStrings.productTitleLabel,
                      validator: Validators.validateProductTitle,
                      maxLength: AppConstants.maxTitleLength,
                    ),
                    const SizedBox(height: AppSizes.s16),

                    // Kategori
                    const Text(
                      AppStrings.categoryLabel,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: AppSizes.s6),
                    categoriesAsync.when(
                      data: (categories) => DropdownButtonFormField<String>(
                        initialValue:
                            categories.any(
                              (category) => category.id == _selectedCategoryId,
                            )
                            ? _selectedCategoryId
                            : null,
                        decoration: const InputDecoration(isDense: true),
                        items: categories.map((cat) {
                          return DropdownMenuItem(
                            value: cat.id,
                            child: Text(cat.name),
                          );
                        }).toList(),
                        onChanged: (val) {
                          setState(() {
                            _selectedCategoryId = val;
                            _selectedCategoryName = categories
                                .firstWhere((c) => c.id == val)
                                .name;
                          });
                        },
                      ),
                      loading: () => const LinearProgressIndicator(),
                      error: (_, _) => const Text('Gagal memuat kategori'),
                    ),
                    const SizedBox(height: AppSizes.s16),

                    // Ukuran
                    const Text(
                      AppStrings.sizeLabel,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: AppSizes.s6),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedSize,
                      decoration: const InputDecoration(isDense: true),
                      items: AppConstants.sizes.map((s) {
                        return DropdownMenuItem(
                          value: s,
                          child: Text(s.toUpperCase()),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) setState(() => _selectedSize = val);
                      },
                    ),
                    const SizedBox(height: AppSizes.s10),
                    AppTextField(
                      controller: _sizeNoteController,
                      label: AppStrings.sizeNoteLabel,
                      maxLength: AppConstants.maxSizeNoteLength,
                    ),
                    const SizedBox(height: AppSizes.s16),

                    // Kondisi
                    const Text(
                      AppStrings.conditionLabel,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: AppSizes.s6),
                    Wrap(
                      spacing: AppSizes.s8,
                      children: [
                        ChoiceChip(
                          label: const Text(AppStrings.conditionLikeNew),
                          selected: _selectedCondition == 'like_new',
                          onSelected: (_) =>
                              setState(() => _selectedCondition = 'like_new'),
                        ),
                        ChoiceChip(
                          label: const Text(AppStrings.conditionGood),
                          selected: _selectedCondition == 'good',
                          onSelected: (_) =>
                              setState(() => _selectedCondition = 'good'),
                        ),
                        ChoiceChip(
                          label: const Text(AppStrings.conditionFair),
                          selected: _selectedCondition == 'fair',
                          onSelected: (_) =>
                              setState(() => _selectedCondition = 'fair'),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSizes.s10),
                    AppTextField(
                      controller: _conditionNoteController,
                      label: AppStrings.conditionNoteLabel,
                      maxLines: 2,
                      maxLength: AppConstants.maxConditionNoteLength,
                    ),
                    const SizedBox(height: AppSizes.s16),

                    // Harga
                    AppTextField(
                      controller: _priceController,
                      label: AppStrings.priceLabel,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      validator: Validators.validatePrice,
                      prefixIcon: const Padding(
                        padding: EdgeInsets.all(14),
                        child: Text(
                          'Rp',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSizes.s16),

                    // Deskripsi
                    AppTextField(
                      controller: _descController,
                      label: AppStrings.descriptionLabel,
                      maxLines: 4,
                      maxLength: AppConstants.maxDescLength,
                      validator: Validators.validateProductDesc,
                    ),
                    const SizedBox(height: AppSizes.s24),

                    // Tombol Simpan
                    AppButton(
                      text: AppStrings.saveEditProduct,
                      isLoading: _isSubmitting,
                      onPressed: () => _handleSave(product),
                    ),
                    const SizedBox(height: AppSizes.s32),
                  ],
                ),
              ),
            ),
          );
        },
        loading: () => const LoadingView(message: 'Memuat data produk...'),
        error: (err, _) => ErrorView(
          message: err.toString(),
          onRetry: () =>
              ref.invalidate(productDetailProvider(widget.productId)),
        ),
      ),
    );
  }
}
