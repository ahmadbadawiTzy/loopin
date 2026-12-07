import '../../../core/widgets/loopin_brand.dart';

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/router/route_names.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/responsive_layout.dart';
import '../../auth/providers/auth_provider.dart';
import '../../catalog/models/product.dart';
import '../../catalog/providers/catalog_provider.dart';
import '../../profile/providers/profile_provider.dart';
import '../providers/product_provider.dart';

class AddProductPage extends ConsumerStatefulWidget {
  const AddProductPage({super.key});

  @override
  ConsumerState<AddProductPage> createState() => _AddProductPageState();
}

class _AddProductPageState extends ConsumerState<AddProductPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _priceController = TextEditingController();
  final _descController = TextEditingController();
  final _sizeNoteController = TextEditingController();
  final _conditionNoteController = TextEditingController();

  final ImagePicker _picker = ImagePicker();
  final List<File> _selectedFiles = [];

  String? _selectedCategoryId;
  String? _selectedCategoryName;
  String _selectedSize = 'm';
  String _selectedCondition = 'good';
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _retrieveLostData();
  }

  Future<void> _retrieveLostData() async {
    try {
      final response = await _picker.retrieveLostData();
      if (response.isEmpty) return;

      final files =
          response.files ??
          (response.file != null ? [response.file!] : <XFile>[]);
      if (files.isEmpty) return;

      final validFiles = <File>[];
      for (final xFile in files) {
        final f = File(xFile.path);
        if (await f.exists() && await f.length() > 0) {
          validFiles.add(f);
        }
      }
      if (!mounted || validFiles.isEmpty) return;
      setState(() {
        for (final f in validFiles) {
          if (_selectedFiles.length < AppConstants.maxPhotos) {
            _selectedFiles.add(f);
          }
        }
      });
    } catch (_) {
      // Abaikan jika platform tidak mendukung retrieveLostData
    }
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

  Future<void> _pickImage(ImageSource source) async {
    final remaining = AppConstants.maxPhotos - _selectedFiles.length;
    if (remaining <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Maksimal ${AppConstants.maxPhotos} foto per produk.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    try {
      final List<XFile> pickedFiles;
      if (source == ImageSource.gallery && remaining > 1) {
        pickedFiles = await _picker.pickMultiImage(
          maxWidth: 1600,
          maxHeight: 1600,
          imageQuality: 85,
          limit: remaining,
        );
      } else {
        final single = await _picker.pickImage(
          source: source,
          maxWidth: 1600,
          maxHeight: 1600,
          imageQuality: 85,
        );
        pickedFiles = single != null ? [single] : const [];
      }

      if (pickedFiles.isEmpty) return;

      final validFiles = <File>[];
      for (final xFile in pickedFiles) {
        final file = File(xFile.path);
        if (await file.exists() && await file.length() > 0) {
          validFiles.add(file);
        }
      }

      if (!mounted) return;
      if (validFiles.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'File foto tidak dapat dibaca. Silakan coba foto lain.',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }

      setState(() {
        for (final file in validFiles) {
          if (_selectedFiles.length < AppConstants.maxPhotos) {
            _selectedFiles.add(file);
          }
        }
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal memilih foto: $e'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _showImageSourceDialog() {
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Ambil Foto dari Kamera'),
              onTap: () {
                Navigator.of(context).pop();
                _pickImage(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Pilih dari Galeri'),
              onTap: () {
                Navigator.of(context).pop();
                _pickImage(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submitProduct() async {
    final userProfile = ref.read(currentUserProfileProvider).asData?.value;
    if (userProfile == null) {
      await context.push(AppRoutes.login);
      return;
    }

    // Periksa apakah penjual sudah memiliki nomor WhatsApp (FR-PRODUCT-002)
    final contact = await ref.read(
      sellerContactProvider(userProfile.uid).future,
    );
    if (contact == null || contact.whatsappNumber.isEmpty) {
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (dialogCtx) => AlertDialog(
          title: const Text('Nomor WhatsApp Diperlukan'),
          content: const Text(
            'Sebelum dapat menjual produk, Anda wajib melengkapi nomor WhatsApp di profil agar calon pembeli dapat menghubungi Anda.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogCtx).pop();
                context.push(AppRoutes.profile);
              },
              child: const Text('Lengkapi Profil'),
            ),
          ],
        ),
      );
      return;
    }

    if (_selectedFiles.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Wajib memilih minimal 1 foto pakaian.'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    }

    if (_selectedCategoryId == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Silakan pilih kategori pakaian.'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    try {
      final productId = const Uuid().v4();
      final controller = ref.read(productControllerProvider.notifier);

      // 1. Upload foto ke Supabase Storage
      final uploadedImages = <ProductImage>[];
      for (int i = 0; i < _selectedFiles.length; i++) {
        final img = await controller.uploadPhoto(
          file: _selectedFiles[i],
          sellerId: userProfile.uid,
          productId: productId,
          sortOrder: i,
        );
        uploadedImages.add(img);
      }

      // 2. Simpan produk ke Supabase
      final priceNum = int.parse(
        _priceController.text.replaceAll(RegExp(r'\D'), ''),
      );
      final now = DateTime.now();

      final product = Product(
        id: productId,
        sellerId: userProfile.uid,
        sellerName: userProfile.fullName,
        sellerCity: userProfile.city,
        categoryId: _selectedCategoryId!,
        categoryName: _selectedCategoryName ?? '',
        title: _titleController.text.trim(),
        searchKeywords: const [],
        description: _descController.text.trim(),
        price: priceNum,
        size: _selectedSize,
        sizeNote: _sizeNoteController.text.trim().isEmpty
            ? null
            : _sizeNoteController.text.trim(),
        condition: _selectedCondition,
        conditionNote: _conditionNoteController.text.trim().isEmpty
            ? null
            : _conditionNoteController.text.trim(),
        status: AppConstants.statusAvailable,
        moderationStatus: AppConstants.modPending,
        images: uploadedImages,
        createdAt: now,
        updatedAt: now,
      );

      await controller.createProduct(product);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(AppStrings.productSubmitSuccess),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
      context.go(AppRoutes.myProducts);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal mengunggah produk: $e'),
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
    final profileAsync = ref.watch(currentUserProfileProvider);
    final profile = profileAsync.asData?.value;

    if (profile?.isAdmin == true) {
      return Scaffold(
        appBar: LoopinAppBar(title: const Text(AppStrings.addProductTitle)),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSizes.s24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: AppColors.tagAdmin.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.admin_panel_settings_rounded,
                    size: 44,
                    color: AppColors.tagAdmin,
                  ),
                ),
                const SizedBox(height: AppSizes.s16),
                const Text(
                  'Akses Penjualan Dibatasi',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSizes.s8),
                const Text(
                  'Akun dengan peran Admin dikhususkan untuk tugas moderasi dan tata kelola platform. Admin tidak diizinkan untuk menjual produk pakaian di katalog.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: AppSizes.s24),
                AppButton(
                  text: 'Buka Admin Console',
                  onPressed: () => context.push(AppRoutes.adminDashboard),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final categoriesAsync = ref.watch(categoriesProvider);

    return Scaffold(
      appBar: LoopinAppBar(title: const Text(AppStrings.addProductTitle)),
      body: ResponsiveContainer(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSizes.s16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Pemilih Foto (1-5 foto)
                const Text(
                  AppStrings.productPhotos,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSizes.s8),

                SizedBox(
                  height: 100,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      // Tombol Tambah Foto
                      if (_selectedFiles.length < AppConstants.maxPhotos)
                        InkWell(
                          onTap: _isSubmitting ? null : _showImageSourceDialog,
                          borderRadius: BorderRadius.circular(AppSizes.radius),
                          child: Container(
                            width: 100,
                            height: 100,
                            margin: const EdgeInsets.only(right: AppSizes.s10),
                            decoration: BoxDecoration(
                              color: AppColors.primarySoft.withValues(
                                alpha: 0.5,
                              ),
                              borderRadius: BorderRadius.circular(
                                AppSizes.radius,
                              ),
                              border: Border.all(
                                color: AppColors.primary.withValues(alpha: 0.6),
                                width: AppSizes.borderStandard,
                              ),
                            ),
                            child: const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.add_photo_alternate_rounded,
                                  size: 30,
                                  color: AppColors.primaryDeep,
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'Tambah Foto',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.primaryDeep,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                      // Daftar Foto Terpilih
                      ..._selectedFiles.asMap().entries.map((entry) {
                        final idx = entry.key;
                        final file = entry.value;

                        return Stack(
                          children: [
                            Container(
                              width: 100,
                              height: 100,
                              margin: const EdgeInsets.only(
                                right: AppSizes.s10,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(
                                  AppSizes.radius,
                                ),
                                border: Border.all(
                                  color: idx == 0
                                      ? AppColors.primaryDeep
                                      : AppColors.border,
                                  width: idx == 0 ? 2 : 1,
                                ),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: Image.file(file, fit: BoxFit.cover),
                            ),
                            if (idx == 0)
                              Positioned(
                                top: 4,
                                left: 4,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryDeep,
                                    borderRadius: BorderRadius.circular(
                                      AppSizes.radiusFull,
                                    ),
                                  ),
                                  child: const Text(
                                    'UTAMA',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 9,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            Positioned(
                              top: 2,
                              right: 12,
                              child: InkWell(
                                onTap: _isSubmitting
                                    ? null
                                    : () {
                                        setState(() {
                                          _selectedFiles.removeAt(idx);
                                        });
                                      },
                                child: Container(
                                  padding: const EdgeInsets.all(2),
                                  decoration: const BoxDecoration(
                                    color: Colors.red,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.close,
                                    size: 16,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      }),
                    ],
                  ),
                ),
                const SizedBox(height: AppSizes.s20),

                // 2. Judul Produk
                AppTextField(
                  controller: _titleController,
                  label: AppStrings.productTitleLabel,
                  hint: AppStrings.productTitleHint,
                  validator: Validators.validateProductTitle,
                  maxLength: AppConstants.maxTitleLength,
                ),
                const SizedBox(height: AppSizes.s16),

                // 3. Kategori Produk
                const Text(
                  AppStrings.categoryLabel,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: AppSizes.s6),
                categoriesAsync.when(
                  data: (categories) => DropdownButtonFormField<String>(
                    initialValue: _selectedCategoryId,
                    decoration: const InputDecoration(
                      hintText: 'Pilih Kategori',
                      isDense: true,
                    ),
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
                    validator: (val) =>
                        val == null ? 'Kategori wajib dipilih.' : null,
                  ),
                  loading: () => const LinearProgressIndicator(),
                  error: (_, _) => const Text('Gagal memuat kategori'),
                ),
                const SizedBox(height: AppSizes.s16),

                // 4. Ukuran Pakaian
                const Text(
                  AppStrings.sizeLabel,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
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
                  hint: 'Misal: Fit to L atau lingkar dada 100 cm',
                  maxLength: AppConstants.maxSizeNoteLength,
                ),
                const SizedBox(height: AppSizes.s16),

                // 5. Kondisi Pakaian
                const Text(
                  AppStrings.conditionLabel,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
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
                  hint: AppStrings.conditionNoteHint,
                  maxLines: 2,
                  maxLength: AppConstants.maxConditionNoteLength,
                ),
                const SizedBox(height: AppSizes.s16),

                // 6. Harga Produk
                AppTextField(
                  controller: _priceController,
                  label: AppStrings.priceLabel,
                  hint: AppStrings.priceHint,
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

                // 7. Deskripsi Lengkap
                AppTextField(
                  controller: _descController,
                  label: AppStrings.descriptionLabel,
                  hint: AppStrings.descriptionHint,
                  maxLines: 4,
                  maxLength: AppConstants.maxDescLength,
                  validator: Validators.validateProductDesc,
                ),
                const SizedBox(height: AppSizes.s24),

                // Tombol Simpan
                AppButton(
                  text: AppStrings.saveProduct,
                  isLoading: _isSubmitting,
                  onPressed: _submitProduct,
                ),
                const SizedBox(height: AppSizes.s32),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
