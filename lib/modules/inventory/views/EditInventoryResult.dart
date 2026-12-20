import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:photo_gallery/app/services/StorageService.dart';
import 'package:photo_gallery/models/inventoryModel.dart';
import 'package:photo_gallery/modules/inventory/controllers/inventory_controller.dart';
import 'package:photo_gallery/modules/settings/controllers/setting_controller.dart';

/// البيانات اللي ترجع بعد الحفظ - يستخدمها Controller.updateInventoryItem
class EditInventoryResult {
  final CategoryModel? category;
  final ItemConditionModel? condition;
  final String description;
  String? brand;
  final PlatformModel? platform;
  final String details;
  final double? itemPrice; // سعر الايتم
  final double? warehousePrice; // سعر المخزن
  final List<File> newImages;
  final int? qty;
  final SizeModel? size; // يظهر فقط لو مفعّل من الإعدادات

  EditInventoryResult({
    required this.category,
    this.brand,
    required this.condition,
    required this.platform,
    required this.description,
    required this.details,
    required this.itemPrice,
    required this.warehousePrice,
    required this.newImages,
    this.qty,
    this.size,
  });
}

/// يفتح ديالوج تعديل كامل لبيانات العنصر
void showEditInventoryDialog(
  InventoryModel item, {
  required List<CategoryModel> categories,
  required List<ItemConditionModel> conditions,
  required List<PlatformModel> platforms,
  List<SizeModel> sizes = const [],
  required Future<void> Function(EditInventoryResult result) onSave,
}) {
  Get.dialog(
    _EditInventoryDialog(
      item: item,
      categories: categories,
      platforms: platforms,
      conditions: conditions,
      sizes: sizes,
      onSave: onSave,
    ),
    barrierDismissible: false,
  );
}

class _EditInventoryDialog extends StatefulWidget {
  final InventoryModel item;
  final List<CategoryModel> categories;
  final List<PlatformModel> platforms;
  final List<ItemConditionModel> conditions;
  final List<SizeModel> sizes;
  final Future<void> Function(EditInventoryResult result) onSave;

  const _EditInventoryDialog({
    required this.item,
    required this.categories,
    required this.platforms,
    required this.conditions,
    required this.sizes,
    required this.onSave,
  });

  @override
  State<_EditInventoryDialog> createState() => _EditInventoryDialogState();
}

class _EditInventoryDialogState extends State<_EditInventoryDialog> {
  final _formKey = GlobalKey<FormState>();
  final ImagePicker _picker = ImagePicker();

  late TextEditingController _descriptionController;
  late TextEditingController _brandingController;
  late TextEditingController _detailsController;
  late TextEditingController _itemPriceController;
  late TextEditingController _warehousePriceController;
  late TextEditingController _qtyController;

  // وضع المنتج (UPC / SKU) + حقول الـ BIO الإجبارية من الإعدادات
  // (نفس منطق زر الـ BIO بصفحة المخزون)
  final bool _isSku =
      (Get.find<StorageLocalService>().readString('product_key') ?? '')
          .trim()
          .toLowerCase() ==
      'sku';
  late final BioRequirements _req = BioRequirements.current(isSku: _isSku);

  // إظهار الحقول حسب الإعدادات — والحقل الإجباري بالـ BIO يظهر دايمًا
  late final bool _showSize = SettingsController.isSizeEnabled || _req.size;
  late final bool _showCondition =
      SettingsController.isConditionEnabled || _req.itemCondition;

  bool _blank(TextEditingController c) => c.text.trim().isEmpty;

  // هل الحقل ناقص؟ (إجباري حسب الإعدادات/الوضع + فاضي) → إطار أحمر
  bool get _categoryMissing => _req.category && _selectedCategory == null;
  bool get _platformMissing => _req.platform && _selectedPlatform == null;
  bool get _conditionMissing =>
      _req.itemCondition && _selectedCondition == null;
  bool get _sizeMissing => _req.size && _selectedSize == null;

  // المقاسات المتاحة حسب الفئة المختارة (المقاس بدون فئة يظهر دايمًا)
  List<SizeModel> get _availableSizes {
    final catId = _selectedCategory?.categoryId;
    if (catId == null) return widget.sizes;
    return widget.sizes
        .where((s) => s.categoryId == null || s.categoryId == catId)
        .toList();
  }
  bool get _brandMissing => _req.brand && _blank(_brandingController);
  bool get _titleMissing => _req.itemTitle && _blank(_descriptionController);
  bool get _detailsMissing {
    final d = _detailsController.text.trim();
    return _req.itemDescr && (d.isEmpty || d == ';');
  }

  bool get _priceMissing =>
      double.tryParse(_itemPriceController.text.trim()) == null;

  // الحقول الإجبارية حسب الإعدادات والناقصة → تمنع الحفظ (نفس الويب)
  List<String> get _requiredMissing => [
    if (_titleMissing) 'Title',
    if (_detailsMissing) 'Description',
    if (_categoryMissing) 'Category',
    if (_platformMissing) 'Platform',
    if (_brandMissing) 'Brand',
    if (_sizeMissing) 'Size',
    if (_conditionMissing) 'Condition',
  ];

  List<String> get _missingFields => [
    if (_titleMissing) 'Title',
    if (_detailsMissing) 'Description',
    if (_priceMissing) 'Price',
    if (_categoryMissing) 'Category',
    if (_platformMissing) 'Platform',
    if (_brandMissing) 'Brand',
    if (_sizeMissing) 'Size',
    if (_conditionMissing) 'Condition',
  ];
  PlatformModel? _selectedPlatform;
  CategoryModel? _selectedCategory;
  ItemConditionModel? _selectedCondition;
  SizeModel? _selectedSize;

  final List<File> _newImages = [];
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();

    final item = widget.item;

    _brandingController = TextEditingController(
      text: item.item?.carBrand?['carBrandName'] ?? "",
    );
    _descriptionController = TextEditingController(
      text: item.item?.itemDescription ?? "",
    );
    _detailsController = TextEditingController(
      text: item.item?.itemDetails ?? "",
    );
    _itemPriceController = TextEditingController(
      text: item.item?.basePrice?.toString() ?? "",
    );
    _warehousePriceController = TextEditingController(
      text: item.sitePrice?.toString(),
    );
    _qtyController = TextEditingController(text: item.qty?.toString());
    final currentCategoryId = item.item?.categoryId;

    if (currentCategoryId != null && widget.categories.isNotEmpty) {
      _selectedCategory = widget.categories.firstWhereOrNull(
        (c) => c.categoryId == currentCategoryId,
      );
    }

    final currentPlatformId = item.item?.platformId;
    print(currentPlatformId);
    if (currentPlatformId != null && widget.platforms.isNotEmpty) {
      _selectedPlatform = widget.platforms.firstWhereOrNull(
        (p) => p.platformId == currentPlatformId,
      );
    }

    final currentConditionId =
        item.itemCondition?.itemConditionId ?? item.itemConditionId;

    if (currentConditionId != null && widget.conditions.isNotEmpty) {
      _selectedCondition = widget.conditions.firstWhereOrNull(
        (c) => c.itemConditionId == currentConditionId,
      );
    }

    final currentSizeId = item.sizeId;
    if (currentSizeId != null && widget.sizes.isNotEmpty) {
      _selectedSize = widget.sizes.firstWhereOrNull(
        (s) => s.sizeId == currentSizeId,
      );
    }

    for (final c in [
      _descriptionController,
      _detailsController,
      _itemPriceController,
      _warehousePriceController,
      _qtyController,
      _brandingController,
    ]) {
      c.addListener(() {
        if (mounted) setState(() {});
      });
    }

    print(item.item!.toJson());
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _brandingController.dispose();
    _detailsController.dispose();
    _itemPriceController.dispose();
    _qtyController.dispose();
    _warehousePriceController.dispose();
    super.dispose();
  }

  Future<void> _captureImage() async {
    try {
      final XFile? photo = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
      );
      if (photo != null) {
        setState(() {
          _newImages.add(File(photo.path));
        });
      }
    } catch (e) {
      print(e);
      Get.snackbar("خطأ", "تعذر فتح الكاميرا");
    }
  }

  void _removeImage(int index) {
    setState(() {
      _newImages.removeAt(index);
    });
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;
    if (_isSaving) return;

    final missing = _requiredMissing;
    if (missing.isNotEmpty) {
      Get.snackbar(
        "حقول إجبارية ناقصة",
        missing.join(', '),
        backgroundColor: Colors.red.withOpacity(0.9),
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(12),
      );
      return;
    }

    setState(() => _isSaving = true);

    final result = EditInventoryResult(
      category: _selectedCategory,
      brand: _brandingController.text.trim(),
      condition: _showCondition ? _selectedCondition : null,
      platform: _selectedPlatform,
      description: _descriptionController.text.trim(),
      details: _detailsController.text.trim(),
      itemPrice: double.tryParse(_itemPriceController.text.trim()) ?? 0,
      warehousePrice:
          double.tryParse(_warehousePriceController.text.trim()) ?? 0,
      newImages: _newImages,
      qty: int.tryParse(_qtyController.text.trim()) ?? 0,
      size: _showSize ? _selectedSize : null,
    );

    await widget.onSave(result);

    if (!mounted) return;
    setState(() => _isSaving = false);
    Get.back();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 480,
          maxHeight: MediaQuery.of(context).size.height * 0.88,
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.edit_rounded, color: Colors.blue),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        "تعديل بيانات العنصر",
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: _isSaving ? null : () => Get.back(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),

                const SizedBox(height: 8),
                const Divider(height: 1),
                const SizedBox(height: 12),

                // ملخص الحقول الناقصة (نفس اللي يخلي زر الـ BIO أحمر)
                if (_missingFields.isNotEmpty) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.red.withOpacity(0.06),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.red.withOpacity(0.4)),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.fingerprint_rounded,
                          color: Colors.red,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            "Missing: ${_missingFields.join(', ')}",
                            style: const TextStyle(
                              color: Colors.red,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],

                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _fieldLabel("الفئة (Category)"),
                        DropdownButtonFormField<CategoryModel>(
                          initialValue: _selectedCategory,
                          isExpanded: true,
                          decoration: _inputDecoration(
                            hint: "اختر الفئة",
                            icon: Icons.category_outlined,
                            isEmpty: _categoryMissing,
                          ),
                          items: widget.categories
                              .map(
                                (c) => DropdownMenuItem(
                                  value: c,
                                  child: Text(c.name ?? "-"),
                                ),
                              )
                              .toList(),
                          onChanged: widget.categories.isEmpty || _isSaving
                              ? null
                              : (value) {
                                  setState(() {
                                    _selectedCategory = value;
                                    // لو المقاس المختار مش تابع للفئة الجديدة نفضّيه
                                    if (_selectedSize != null &&
                                        !_availableSizes.contains(
                                          _selectedSize,
                                        )) {
                                      _selectedSize = null;
                                    }
                                  });
                                },
                          hint: widget.categories.isEmpty
                              ? const Text(
                                  "سيتم تحميل الفئات من الـ API",
                                  style: TextStyle(fontSize: 12),
                                )
                              : null,
                        ),

                        const SizedBox(height: 16),
                        _fieldLabel("المنصة (Platform)"),
                        DropdownButtonFormField<PlatformModel>(
                          initialValue: _selectedPlatform,
                          isExpanded: true,
                          decoration: _inputDecoration(
                            hint: "اختر المنصة",
                            icon: Icons.devices_other_outlined,
                            isEmpty: _platformMissing,
                          ),
                          items: widget.platforms
                              .map(
                                (p) => DropdownMenuItem(
                                  value: p,
                                  child: Text(p.description ?? "-"),
                                ),
                              )
                              .toList(),
                          onChanged: widget.platforms.isEmpty || _isSaving
                              ? null
                              : (value) {
                                  setState(() => _selectedPlatform = value);
                                },
                          hint: widget.platforms.isEmpty
                              ? const Text(
                                  "سيتم تحميل المنصات من الـ API",
                                  style: TextStyle(fontSize: 12),
                                )
                              : null,
                        ),

                        const SizedBox(height: 16),

                        if (_showCondition) ...[
                          _fieldLabel("الحالة (Condition)"),
                          DropdownButtonFormField<ItemConditionModel>(
                            initialValue: _selectedCondition,
                            isExpanded: true,
                            decoration: _inputDecoration(
                              hint: "اختر الحالة",
                              icon: Icons.flag_outlined,
                              isEmpty: _conditionMissing,
                            ),
                            items: widget.conditions
                                .map(
                                  (c) => DropdownMenuItem(
                                    value: c,
                                    child: Text(c.description ?? "-"),
                                  ),
                                )
                                .toList(),
                            onChanged: widget.conditions.isEmpty || _isSaving
                                ? null
                                : (value) {
                                    setState(() => _selectedCondition = value);
                                  },
                            hint: widget.conditions.isEmpty
                                ? const Text(
                                    "سيتم تحميل الحالات من الـ API",
                                    style: TextStyle(fontSize: 12),
                                  )
                                : null,
                          ),

                          const SizedBox(height: 16),
                        ],

                        if (_showSize) ...[
                          _fieldLabel("المقاس (Size)"),
                          DropdownButtonFormField<SizeModel>(
                            // المفتاح يعيد بناء الحقل لما تتغير الفئة/القيمة
                            key: ValueKey(
                              '${_selectedCategory?.categoryId}_${_selectedSize?.sizeId}',
                            ),
                            initialValue: _selectedSize,
                            isExpanded: true,
                            decoration: _inputDecoration(
                              hint: "اختر المقاس",
                              icon: Icons.straighten_rounded,
                              isEmpty: _sizeMissing,
                            ),
                            items: _availableSizes
                                .map(
                                  (s) => DropdownMenuItem(
                                    value: s,
                                    child: Text(s.description ?? "-"),
                                  ),
                                )
                                .toList(),
                            onChanged: _availableSizes.isEmpty || _isSaving
                                ? null
                                : (value) {
                                    setState(() => _selectedSize = value);
                                  },
                            hint: widget.sizes.isEmpty
                                ? const Text(
                                    "سيتم تحميل المقاسات من الـ API",
                                    style: TextStyle(fontSize: 12),
                                  )
                                : _availableSizes.isEmpty
                                ? const Text(
                                    "لا توجد مقاسات لهذه الفئة",
                                    style: TextStyle(fontSize: 12),
                                  )
                                : null,
                          ),
                          const SizedBox(height: 16),
                        ],

                        _fieldLabel("الوصف"),
                        TextFormField(
                          controller: _descriptionController,
                          maxLines: 2,
                          enabled: !_isSaving,
                          decoration: _inputDecoration(
                            hint: "اكتب وصف المنتج",
                            icon: Icons.description_outlined,
                            isEmpty: _titleMissing,
                          ),
                        ),

                        const SizedBox(height: 16),

                        _fieldLabel("التفاصيل"),
                        TextFormField(
                          controller: _detailsController,
                          maxLines: 3,
                          enabled: !_isSaving,
                          decoration: _inputDecoration(
                            hint: "اكتب تفاصيل إضافية",
                            icon: Icons.list_alt_rounded,
                            isEmpty: _detailsMissing,
                          ),
                        ),

                        const SizedBox(height: 16),

                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _fieldLabel("التكلفة (Price)"),
                                  TextFormField(
                                    controller: _itemPriceController,
                                    enabled: !_isSaving,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                          decimal: true,
                                        ),
                                    decoration: _inputDecoration(
                                      hint: "0.00",
                                      icon: Icons.sell_outlined,
                                      isEmpty: _priceMissing,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _fieldLabel("سعر المخزن"),
                                  TextFormField(
                                    controller: _warehousePriceController,
                                    enabled: !_isSaving,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                          decimal: true,
                                        ),
                                    decoration: _inputDecoration(
                                      hint: "0.00",
                                      icon: Icons.warehouse_outlined,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),

                        _fieldLabel("الكمية"),
                        TextFormField(
                          controller: _qtyController,
                          enabled: !_isSaving,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: _inputDecoration(
                            hint: "0",
                            icon: Icons.production_quantity_limits,
                          ),
                        ),

                        const SizedBox(height: 18),
                        _fieldLabel("Brand"),
                        TextFormField(
                          controller: _brandingController,
                          enabled: !_isSaving,
                          decoration: _inputDecoration(
                            hint: "اكتب الماركة",
                            icon: Icons.branding_watermark,
                            isEmpty: _brandMissing,
                          ),
                        ),
                        const SizedBox(height: 18),
                        _fieldLabel("الصور"),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            ..._newImages.asMap().entries.map((entry) {
                              final index = entry.key;
                              final file = entry.value;
                              return Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(14),
                                    child: Image.file(
                                      file,
                                      width: 72,
                                      height: 72,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                  Positioned(
                                    top: -6,
                                    right: -6,
                                    child: InkWell(
                                      onTap: _isSaving
                                          ? null
                                          : () => _removeImage(index),
                                      child: Container(
                                        padding: const EdgeInsets.all(2),
                                        decoration: const BoxDecoration(
                                          color: Colors.red,
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.close_rounded,
                                          size: 14,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            }),

                            InkWell(
                              onTap: _isSaving ? null : _captureImage,
                              borderRadius: BorderRadius.circular(14),
                              child: Container(
                                width: 72,
                                height: 72,
                                decoration: BoxDecoration(
                                  color: Colors.blue.withOpacity(0.08),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: Colors.blue.withOpacity(0.3),
                                  ),
                                ),
                                child: const Icon(
                                  Icons.camera_alt_rounded,
                                  color: Colors.blue,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _isSaving ? null : () => Get.back(),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text("إلغاء"),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: GetBuilder<InventoryController>(
                        builder: (controller) => ElevatedButton(
                          onPressed: _isSaving ? null : _handleSave,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: _isSaving
                              ? Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Text(
                                      controller.isUploadingImages
                                          ? "جاري رفع الصور..."
                                          : "جاري الحفظ...",
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                )
                              : const Text(
                                  "حفظ",
                                  style: TextStyle(color: Colors.white),
                                ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _fieldLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Colors.black54,
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
    bool isEmpty = false,
  }) {
    final borderColor = isEmpty ? Colors.red : Colors.grey.shade300;
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon, size: 20),
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: borderColor, width: isEmpty ? 1.5 : 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Colors.blue, width: 1.5),
      ),
    );
  }
}
