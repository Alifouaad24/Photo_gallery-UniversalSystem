import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:photo_gallery/app/services/StorageService.dart';
import 'package:photo_gallery/models/inventoryModel.dart';
import 'package:photo_gallery/modules/settings/controllers/setting_controller.dart';

/// البيانات اللي ترجع بعد تعبئة بيانات المنتج الجديد
class NewItemDetailsResult {
  final CategoryModel? category;
  final PlatformModel? platform;
  final ItemConditionModel? condition;
  final String description;
  final String details;
  final double? itemPrice;
  final double? warehousePrice;
  final int? qty; // <-- جديد
  final SizeModel? size; // يظهر فقط لو مفعّل من الإعدادات
  final String? brand; // يظهر فقط لو مفعّل بحقول الـ BIO

  NewItemDetailsResult({
    required this.category,
    required this.platform,
    required this.condition,
    required this.description,
    required this.details,
    required this.itemPrice,
    required this.warehousePrice,
    required this.qty, // <-- جديد
    this.size,
    this.brand,
  });
}

/// يفتح ديالوج تعبئة بيانات منتج جديد (يُستخدم بشاشة الكاميرا وقت
/// AddToItemAndInventory = true). ما فيه التقاط صور هنا لأن الصور
/// نفسها تُلتقط أصلاً من شاشة الكاميرا.
void showAddItemDetailsDialog({
  required List<CategoryModel> categories,
  required List<ItemConditionModel> conditions,
  required List<PlatformModel> platforms,
  List<SizeModel> sizes = const [],
  NewItemDetailsResult? initialValue,
  required void Function(NewItemDetailsResult result) onSave,
}) {
  Get.dialog(
    _AddItemDetailsDialog(
      categories: categories,
      conditions: conditions,
      platforms: platforms,
      sizes: sizes,
      initialValue: initialValue,
      onSave: onSave,
    ),
    barrierDismissible: false,
  );
}

class _AddItemDetailsDialog extends StatefulWidget {
  final List<CategoryModel> categories;
  final List<PlatformModel> platforms;
  final List<ItemConditionModel> conditions;
  final List<SizeModel> sizes;
  final NewItemDetailsResult? initialValue;
  final void Function(NewItemDetailsResult result) onSave;

  const _AddItemDetailsDialog({
    required this.categories,
    required this.platforms,
    required this.conditions,
    required this.sizes,
    required this.initialValue,
    required this.onSave,
  });

  @override
  State<_AddItemDetailsDialog> createState() => _AddItemDetailsDialogState();
}

class _AddItemDetailsDialogState extends State<_AddItemDetailsDialog> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _descriptionController;
  late TextEditingController _detailsController;
  late TextEditingController _itemPriceController;
  late TextEditingController _warehousePriceController;
  late TextEditingController _qtyController; // <-- جديد
  late TextEditingController _brandController;

  // حقول الـ BIO الإجبارية حسب وضع المنتج (UPC / SKU)
  final bool _isSku =
      (Get.find<StorageLocalService>().readString('product_key') ?? '')
          .trim()
          .toLowerCase() ==
      'sku';
  late final BioRequirements _req = BioRequirements.current(isSku: _isSku);

  // إظهار الحقول حسب الإعدادات — والحقل المفعّل بالـ BIO يظهر دايمًا
  late final bool _showSize = SettingsController.isSizeEnabled || _req.size;
  late final bool _showCondition =
      SettingsController.isConditionEnabled || _req.itemCondition;
  late final bool _showBrand = _req.brand;

  CategoryModel? _selectedCategory;
  ItemConditionModel? _selectedCondition;
  PlatformModel? _selectedPlatform;
  SizeModel? _selectedSize;

  // المقاسات المتاحة حسب الفئة المختارة (المقاس بدون فئة يظهر دايمًا)
  List<SizeModel> get _availableSizes {
    final catId = _selectedCategory?.categoryId;
    if (catId == null) return widget.sizes;
    return widget.sizes
        .where((s) => s.categoryId == null || s.categoryId == catId)
        .toList();
  }

  @override
  void initState() {
    super.initState();

    final initial = widget.initialValue;

    _descriptionController = TextEditingController(
      text: initial?.description ?? "",
    );
    _detailsController = TextEditingController(text: initial?.details ?? "");
    _itemPriceController = TextEditingController(
      text: initial?.itemPrice?.toString() ?? "",
    );
    _warehousePriceController = TextEditingController(
      text: initial?.warehousePrice?.toString() ?? "",
    );
    _qtyController = TextEditingController(
      text: initial?.qty?.toString() ?? "1",
    ); // <-- جديد
    _brandController = TextEditingController(text: initial?.brand ?? "");

    _selectedCategory = initial?.category;
    _selectedCondition = initial?.condition;
    _selectedPlatform = initial?.platform;

    // نطابقه مع نسخة من القائمة الحالية عشان الـ Dropdown يلاقيه
    final initialSizeId = initial?.size?.sizeId;
    if (initialSizeId != null) {
      _selectedSize = widget.sizes.firstWhereOrNull(
        (s) => s.sizeId == initialSizeId,
      );
    }
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _detailsController.dispose();
    _itemPriceController.dispose();
    _warehousePriceController.dispose();
    _qtyController.dispose(); // <-- جديد
    _brandController.dispose();
    super.dispose();
  }

  void _handleSave() {
    final result = NewItemDetailsResult(
      category: _selectedCategory,
      platform: _selectedPlatform,
      condition: _showCondition ? _selectedCondition : null,
      brand: _showBrand && _brandController.text.trim().isNotEmpty
          ? _brandController.text.trim()
          : null,
      description: _descriptionController.text.trim(),
      details: _detailsController.text.trim(),
      itemPrice: double.tryParse(_itemPriceController.text.trim()),
      warehousePrice: double.tryParse(_warehousePriceController.text.trim()),
      qty: int.tryParse(_qtyController.text.trim()),
      size: _showSize ? _selectedSize : null,
    );

    print('========== New Item Details ==========');
    print('Category: ${result.category}');
    print('Platform: ${result.platform}');
    print('Condition: ${result.condition}');
    print('Description: ${result.description}');
    print('Details: ${result.details}');
    print('Item Price: ${result.itemPrice}');
    print('Warehouse Price: ${result.warehousePrice}');
    print('Qty: ${result.qty}');
    print('Size: ${result.size?.description} (id: ${result.size?.sizeId})');
    print('Brand: ${result.brand}');
    print('=======================================');

    widget.onSave(result);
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
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                /// -------- Header --------
                Row(
                  children: [
                    const Icon(Icons.inventory_2_outlined, color: Colors.blue),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        "بيانات المنتج الجديد",
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Get.back(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),

                const SizedBox(height: 8),
                const Divider(height: 1),
                const SizedBox(height: 16),

                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        /// -------- Category dropdown --------
                        _fieldLabel("الفئة (Category)"),
                        DropdownButtonFormField<CategoryModel>(
                          initialValue: _selectedCategory,
                          isExpanded: true,
                          decoration: _inputDecoration(
                            hint: "اختر الفئة",
                            icon: Icons.category_outlined,
                          ),
                          items: widget.categories
                              .map(
                                (c) => DropdownMenuItem(
                                  value: c,
                                  child: Text(c.name ?? "-"),
                                ),
                              )
                              .toList(),
                          onChanged: widget.categories.isEmpty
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
                          validator: (value) =>
                              value == null ? "اختر الفئة" : null,
                        ),

                        const SizedBox(height: 16),

                        /// -------- Platform dropdown --------
                        _fieldLabel("المنصة (Platform)"),
                        DropdownButtonFormField<PlatformModel>(
                          initialValue: _selectedPlatform,
                          isExpanded: true,
                          decoration: _inputDecoration(
                            hint: "اختر المنصة",
                            icon: Icons.storefront_outlined,
                          ),
                          items: widget.platforms
                              .map(
                                (p) => DropdownMenuItem(
                                  value: p,
                                  child: Text(p.description ?? "-"),
                                ),
                              )
                              .toList(),
                          onChanged: widget.platforms.isEmpty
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

                        /// -------- Condition dropdown (حسب الإعدادات) --------
                        if (_showCondition) ...[
                          _fieldLabel("الحالة (Condition)"),
                          DropdownButtonFormField<ItemConditionModel>(
                            initialValue: _selectedCondition,
                            isExpanded: true,
                            decoration: _inputDecoration(
                              hint: "اختر الحالة",
                              icon: Icons.flag_outlined,
                            ),
                            items: widget.conditions
                                .map(
                                  (c) => DropdownMenuItem(
                                    value: c,
                                    child: Text(c.description ?? "-"),
                                  ),
                                )
                                .toList(),
                            onChanged: widget.conditions.isEmpty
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
                            validator: (value) =>
                                value == null ? "اختر الحالة" : null,
                          ),

                          const SizedBox(height: 16),
                        ],

                        /// -------- Size (حسب الإعدادات) --------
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
                            ),
                            items: _availableSizes
                                .map(
                                  (s) => DropdownMenuItem(
                                    value: s,
                                    child: Text(s.description ?? "-"),
                                  ),
                                )
                                .toList(),
                            onChanged: _availableSizes.isEmpty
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

                        /// -------- Brand (حسب حقول الـ BIO) --------
                        if (_showBrand) ...[
                          _fieldLabel("الماركة (Brand)"),
                          TextFormField(
                            controller: _brandController,
                            decoration: _inputDecoration(
                              hint: "اكتب الماركة",
                              icon: Icons.branding_watermark,
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],

                        /// -------- Description --------
                        _fieldLabel("الوصف"),
                        TextFormField(
                          controller: _descriptionController,
                          maxLines: 2,
                          decoration: _inputDecoration(
                            hint: "اكتب وصف المنتج",
                            icon: Icons.description_outlined,
                          ),
                          validator: (value) =>
                              (value == null || value.trim().isEmpty)
                              ? "أدخل الوصف"
                              : null,
                        ),

                        const SizedBox(height: 16),

                        /// -------- Details --------
                        _fieldLabel("التفاصيل"),
                        TextFormField(
                          controller: _detailsController,
                          maxLines: 3,
                          decoration: _inputDecoration(
                            hint: "اكتب تفاصيل إضافية",
                            icon: Icons.list_alt_rounded,
                          ),
                          validator: (value) =>
                              (value == null || value.trim().isEmpty)
                              ? "أدخل التفاصيل"
                              : null,
                        ),

                        const SizedBox(height: 16),

                        /// -------- Quantity --------
                        _fieldLabel("الكمية"),
                        TextFormField(
                          controller: _qtyController,
                          keyboardType: TextInputType.number,
                          decoration: _inputDecoration(
                            hint: "0",
                            icon: Icons.numbers_rounded,
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return "أدخل الكمية";
                            }
                            if (int.tryParse(value.trim()) == null) {
                              return "رقم غير صحيح";
                            }
                            return null;
                          },
                        ),

                        const SizedBox(height: 16),

                        /// -------- Item price + Warehouse price --------
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _fieldLabel("سعر الايتم"),
                                  TextFormField(
                                    controller: _itemPriceController,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                          decimal: true,
                                        ),
                                    decoration: _inputDecoration(
                                      hint: "0.00",
                                      icon: Icons.sell_outlined,
                                    ),
                                    validator: (value) {
                                      if (value == null ||
                                          value.trim().isEmpty) {
                                        return "أدخل السعر";
                                      }
                                      if (double.tryParse(value.trim()) ==
                                          null) {
                                        return "رقم غير صحيح";
                                      }
                                      return null;
                                    },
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
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                /// -------- Actions --------
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Get.back(),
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
                      child: ElevatedButton(
                        onPressed: _handleSave,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          "حفظ",
                          style: TextStyle(color: Colors.white),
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
  }) {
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
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Colors.blue, width: 1.5),
      ),
    );
  }
}
