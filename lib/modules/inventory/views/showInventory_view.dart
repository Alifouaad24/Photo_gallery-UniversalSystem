import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:photo_view/photo_view.dart';
import 'package:photo_view/photo_view_gallery.dart';
import 'package:photo_gallery/app/Routes/app_routes.dart';
import 'package:photo_gallery/app/services/StorageService.dart';
import 'package:photo_gallery/models/inventoryModel.dart';
import 'package:photo_gallery/modules/camera/controllers/camera_controller.dart';
import 'package:photo_gallery/modules/inventory/controllers/inventory_controller.dart';
import 'package:photo_gallery/modules/inventory/views/BarcodeScannerView.dart';
import 'package:photo_gallery/modules/inventory/views/EditInventoryResult.dart';
import 'package:photo_gallery/modules/settings/controllers/setting_controller.dart';

/// -------- Design tokens --------
class _Palette {
  static const bg = Color(0xFFF4F6F9);
  static const card = Colors.white;
  static const border = Color(0xFFEDEFF3);
  static const ink = Color(0xFF1B1F27);
  static const inkMuted = Color(0xFF6B7280);
  static const primary = Color(0xFF3457D5);
  static const primarySoft = Color(0xFFEFF2FF);
  static const success = Color(0xFF1CA97C);
  static const successSoft = Color(0xFFE7F8F2);
  static const danger = Color(0xFFE0473A);
  static const dangerSoft = Color(0xFFFCEBEA);
}

class ShowinventoryView extends StatelessWidget {
  ShowinventoryView({super.key});
  final TextEditingController searchController = TextEditingController();

  Future<void> _openCameraForNewItem() async {
    var cameraController = Get.find<CameraGetController>();
    cameraController.AddToItemAndInventory = true;
    cameraController.ItemUpc = '';
    cameraController.update();

    final changed = await Get.toNamed(Routes.cameraSession);
    if (changed == true) {
      Get.toNamed(Routes.gallery);
    }
  }

  /// ترتيب بسيط: العناصر اللي الـ BIO تبعها ناقص (حسب الإعدادات)
  /// دايمًا فوق، والمنجزة تحت.
  List<InventoryModel> _sorted(List<InventoryModel> list) {
    final isSku =
        (Get.find<StorageLocalService>().readString('product_key') ?? '')
            .trim()
            .toLowerCase() ==
        'sku';
    final req = BioRequirements.current(isSku: isSku);
    final sortedList = [...list];
    sortedList.sort((a, b) {
      final aDone = a.missingBioFields(req, isSku: isSku).isEmpty;
      final bDone = b.missingBioFields(req, isSku: isSku).isEmpty;
      if (aDone == bDone) return 0;
      return aDone ? 1 : -1; // الغير منجز (false) يطلع الأول
    });
    return sortedList;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _Palette.bg,
      appBar: AppBar(
        backgroundColor: _Palette.card,
        elevation: 0,
        foregroundColor: _Palette.ink,
        title: const Text(
          "Inventory",
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: GetBuilder<InventoryController>(
        builder: (controller) {
          // ✅ ما عاد فيه early return هنا يدمّر الصفحة كلها وقت التحميل.
          // البحث + شريط العداد/الفلتر يبقوا مبنيين طول الوقت، والـ loading
          // يظهر بس جوا منطقة الليست (Expanded تحت).

          if (controller.errorMessage != null) {
            return Center(
              child: Text(
                controller.errorMessage!,
                style: const TextStyle(color: Colors.red, fontSize: 16),
              ),
            );
          }

          if (controller.inventoryList.isEmpty && !controller.isLoadingInv) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    "No Inventory Found",
                    style: TextStyle(fontSize: 18),
                  ),
                  const SizedBox(height: 14),
                  _cameraButton(onTap: _openCameraForNewItem),
                ],
              ),
            );
          }

          final items = _sorted(controller.filteredInventory);

          return Column(
            children: [
              /// -------- بحث + مسح باركود --------
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: searchController,
                        onChanged: controller.searchInventory,
                        decoration: InputDecoration(
                          hintText: "Search UPC, SKU, Model, Product...",
                          hintStyle: TextStyle(
                            color: _Palette.inkMuted,
                            fontSize: 13,
                          ),
                          prefixIcon: Icon(
                            Icons.search_rounded,
                            color: _Palette.inkMuted,
                          ),
                          filled: true,
                          fillColor: _Palette.card,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 0,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(color: _Palette.border),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(color: _Palette.border),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: const BorderSide(
                              color: _Palette.primary,
                              width: 1.4,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () async {
                        final code = await Get.to<String>(
                          () => const BarcodeScannerView(),
                        );
                        if (code != null) {
                          searchController.text = code;
                          controller.searchInventory(code);
                        }
                      },
                      child: Container(
                        height: 52,
                        width: 52,
                        decoration: BoxDecoration(
                          color: _Palette.primary,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: _Palette.primary.withOpacity(0.25),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.qr_code_scanner_rounded,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              /// -------- شريط العدّاد + الفلتر --------
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.grey.shade200),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.04),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Count
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(9),
                            decoration: BoxDecoration(
                              color: Colors.blue.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.inventory_2_outlined,
                              color: Colors.blue,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                "Inventory",
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey,
                                ),
                              ),
                              Text(
                                "${controller.inventoryList.length} Items",
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),

                      // Filter
                      // ⚠️ initialSelection يتقرأ مرة وحدة بس أول ما الـ widget
                      // يتبنى. بما إن الشاشة ما عادت تنهدم وترجع تتبنى وقت
                      // التحميل، هذا كافي يخلي الاختيار يثبت. لو تبي تخلي
                      // الفلتر يعكس دايمًا الحالة الفعلية حتى بعد أي rebuild
                      // مستقبلي، ضيف حقل `selectedFilter` بالـ Controller
                      // وحدّثه جوا كل دالة فلترة، واربطه هنا بدل 'All' الثابتة.
                      DropdownMenu<String>(
                        initialSelection: 'All',
                        width: 170,
                        leadingIcon: const Icon(
                          Icons.filter_list_rounded,
                          size: 20,
                        ),
                        inputDecorationTheme: InputDecorationTheme(
                          filled: true,
                          fillColor: Colors.grey.shade50,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: Colors.grey.shade200),
                          ),
                        ),
                        dropdownMenuEntries: const [
                          DropdownMenuEntry(value: 'All', label: 'All Items'),
                          DropdownMenuEntry(
                            value: 'Under proccess',
                            label: 'Under Process',
                          ),
                          DropdownMenuEntry(
                            value: 'Complated',
                            label: 'Completed',
                          ),
                        ],
                        onSelected: (value) {
                          if (value == 'All') {
                            controller.getInventory(controller.busId!);
                          } else if (value == 'Complated') {
                            controller.getComplatedItems(controller.busId!);
                          } else if (value == 'Under proccess') {
                            controller.getAllUnderProcessItems(
                              controller.busId!,
                            );
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),

              /// -------- القائمة: هنا بس نتحكم بالـ loading --------
              Expanded(
                child: controller.isLoadingInv
                    ? const Center(child: CircularProgressIndicator())
                    : items.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text(
                              "No Results Found",
                              style: TextStyle(fontSize: 16),
                            ),
                            const SizedBox(height: 14),
                            _cameraButton(onTap: _openCameraForNewItem),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.only(top: 4, bottom: 16),
                        itemCount: items.length,
                        itemBuilder: (_, index) =>
                            _SimpleInventoryCard(item: items[index]),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

Widget _cameraButton({required VoidCallback onTap}) {
  return OutlinedButton.icon(
    onPressed: onTap,
    icon: const Icon(Icons.camera_alt_rounded),
    label: const Text("Camera"),
    style: OutlinedButton.styleFrom(
      foregroundColor: _Palette.primary,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      side: const BorderSide(color: _Palette.primary),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  );
}

/// -------- كارت مبسط: صورة كبيرة + 3 أيقونات حالة + الكمية --------
class _SimpleInventoryCard extends StatelessWidget {
  final InventoryModel item;

  const _SimpleInventoryCard({required this.item});

  Future<void> _confirmDeleteInventory(BuildContext context) async {
    final inventoryId = item.inventoryId;

    if (inventoryId == null) return;

    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Row(
          children: [
            Icon(Icons.delete_outline_rounded, color: Colors.red),
            SizedBox(width: 5),
            Text("Delete Inventory"),
          ],
        ),
        content: const Text(
          "Are you sure you want to remove this item from inventory? "
          "The original product will not be deleted.",
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text("Cancel"),
          ),
          ElevatedButton.icon(
            onPressed: () => Get.back(result: true),
            icon: const Icon(Icons.delete_outline),
            label: const Text("Delete"),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await Get.find<InventoryController>().deleteInventoryItem(inventoryId);
    }
  }

  void _openBioDialog(BuildContext context) {
    final controller = Get.find<InventoryController>();
    showEditInventoryDialog(
      item,
      platforms: controller.platforms,
      categories: controller.categories,
      conditions: controller.conditions,
      sizes: controller.sizes,
      onSave: (result) async {
        await controller.updateInventoryItem(item.inventoryId!, result);
      },
    );
  }

  void _openUpcDialog(BuildContext context) {
    final controller = Get.find<InventoryController>();
    Get.dialog(
      _EditUpcDialog(
        initialUpc: item.upc ?? item.item?.upc ?? "",
        onSave: (newUpc) =>
            controller.updateInventoryUpc(item.item!.itemId!, newUpc),
      ),
      barrierDismissible: false,
    );
  }

  void _openImageViewer(BuildContext context) {
    final urls = (item.item?.images ?? [])
        .map((img) => img.imageUrl ?? "")
        .where((u) => u.isNotEmpty)
        .toList();

    if (urls.isEmpty) return;

    Navigator.of(context).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => _ImageGalleryViewer(
          imageUrls: urls,
          heroTagPrefix: 'inv-image-${item.inventoryId}',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasImage = item.item?.images.isNotEmpty ?? false;
    final imageUrl = hasImage ? item.item!.images.first.imageUrl : null;

    // product_key من الـ SharedPreferences: لو sku نعرض SKU، غير كده UPC
    final isSku =
        (Get.find<StorageLocalService>().readString('product_key') ?? '')
            .trim()
            .toLowerCase() ==
        'sku';

    final hasUpc = (item.upc ?? item.item?.upc ?? "").isNotEmpty;
    final hasSku = (item.sku ?? item.item?.sku ?? "").isNotEmpty;
    // الحقول الناقصة حسب إعدادات الـ BIO (Size / Brand / Platform / Category / Condition)
    final missingBio = item.missingBioFields(
      BioRequirements.current(isSku: isSku),
      isSku: isSku,
    );
    final isBio = missingBio.isEmpty;

    final isScraped = item.item?.isScraped == true;

    final qty = item.qty ?? 0;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: _Palette.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _Palette.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          /// -------- صورة كبيرة (بتفتح المعرض الكامل عند الضغط) --------
          GestureDetector(
            onTap: hasImage ? () => _openImageViewer(context) : null,
            child: AspectRatio(
              aspectRatio: 1.5,
              child: hasImage
                  ? Hero(
                      tag: 'inv-image-${item.inventoryId}',
                      child: Image.network(
                        imageUrl ?? "",
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          color: _Palette.bg,
                          child: Icon(
                            Icons.image_not_supported_outlined,
                            size: 40,
                            color: _Palette.inkMuted,
                          ),
                        ),
                      ),
                    )
                  : Container(
                      color: _Palette.bg,
                      child: Icon(
                        Icons.image_not_supported_outlined,
                        size: 40,
                        color: _Palette.inkMuted,
                      ),
                    ),
            ),
          ),

          /// -------- 3 أيقونات حالة + الكمية --------
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                _StatusIcon(
                  icon: isSku
                      ? Icons.text_fields_rounded
                      : Icons.qr_code_rounded,
                  label: isSku ? "SKU" : "UPC",
                  done: isSku ? hasSku : hasUpc,
                  onTap: () => _showCodeDialog(isSku: isSku),
                ),
                const SizedBox(width: 8),
                _StatusIcon(
                  icon: Icons.fingerprint_rounded,
                  label: "BIO",
                  done: isBio,
                  tooltip: isBio
                      ? 'Complete'
                      : 'Missing: ${missingBio.join(', ')}',
                  // لو ناقص، الضغط بيفتح ديالوج إكمال البيانات وحفظها
                  onTap: () => _openBioDialog(context),
                ),
                const SizedBox(width: 8),
                _StatusIcon(
                  icon: Icons.travel_explore_rounded,
                  label: "Scrape",
                  done: isScraped,
                ),

                const Spacer(),

                _QtyBadge(qty: qty),

                const SizedBox(width: 6),

                Builder(
                  builder: (context) {
                    final controller = Get.find<InventoryController>();

                    final isDeleting =
                        item.inventoryId != null &&
                        controller.isDeletingInventory(item.inventoryId!);

                    return Container(
                      decoration: BoxDecoration(
                        color: _Palette.dangerSoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: IconButton(
                        tooltip: "Delete from inventory",
                        onPressed: isDeleting
                            ? null
                            : () => _confirmDeleteInventory(context),
                        icon: isDeleting
                            ? const SizedBox(
                                width: 19,
                                height: 19,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: _Palette.danger,
                                ),
                              )
                            : const Icon(
                                Icons.delete_outline_rounded,
                                color: _Palette.danger,
                                size: 22,
                              ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showCodeDialog({required bool isSku}) {
    final currentSku = item.sku ?? item.item?.sku ?? "";
    final currentUpc = item.upc ?? item.item?.upc ?? "";
    final itemId = item.item?.itemId;

    Get.dialog(
      _CodeDialog(
        title: isSku ? "Product SKU" : "Product UPC",
        label: isSku ? "SKU" : "UPC",
        initialValue: isSku ? currentSku : currentUpc,
        isNumeric: !isSku,
        // بدون itemId ما نقدر نعدل → نخفي القلم
        onSave: itemId == null
            ? null
            : (newValue) => Get.find<InventoryController>().updateUpcSku(
                itemId: itemId,
                // الـ API بيكتب القيمتين → نبعت الثانية زي ما هي
                sku: isSku ? newValue : currentSku,
                upc: isSku ? currentUpc : newValue,
              ),
      ),
    );
  }
}

/// -------- ديالوج عرض الكود (SKU/UPC) + قلم للتعديل --------
class _CodeDialog extends StatefulWidget {
  final String title;
  final String label;
  final String initialValue;
  final bool isNumeric;
  final Future<bool> Function(String value)? onSave;

  const _CodeDialog({
    required this.title,
    required this.label,
    required this.initialValue,
    required this.isNumeric,
    required this.onSave,
  });

  @override
  State<_CodeDialog> createState() => _CodeDialogState();
}

class _CodeDialogState extends State<_CodeDialog> {
  late final TextEditingController _controller;
  late String _value;
  bool _isEditing = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _value = widget.initialValue;
    _controller = TextEditingController(text: _value);
    _controller.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _startEdit() {
    _controller.text = _value;
    setState(() => _isEditing = true);
  }

  void _cancelEdit() {
    _controller.text = _value;
    setState(() => _isEditing = false);
  }

  Future<void> _scan() async {
    final code = await Get.to<String>(() => const BarcodeScannerView());
    if (code != null && code.isNotEmpty) _controller.text = code;
  }

  Future<void> _save() async {
    final newValue = _controller.text.trim();
    if (newValue.isEmpty || _isSaving || widget.onSave == null) return;
    if (newValue == _value) {
      setState(() => _isEditing = false);
      return;
    }

    setState(() => _isSaving = true);
    final ok = await widget.onSave!(newValue);
    if (!mounted) return;
    setState(() {
      _isSaving = false;
      if (ok) {
        _value = newValue;
        _isEditing = false;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final canEdit = widget.onSave != null;
    final isEmptyInput = _controller.text.trim().isEmpty;

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: Row(
        children: [
          Expanded(child: Text(widget.title)),
          if (canEdit && !_isEditing)
            IconButton(
              tooltip: "Edit ${widget.label}",
              onPressed: _startEdit,
              icon: const Icon(Icons.edit_rounded, color: _Palette.primary),
            ),
        ],
      ),
      content: _isEditing
          ? TextField(
              controller: _controller,
              enabled: !_isSaving,
              autofocus: true,
              keyboardType: widget.isNumeric
                  ? TextInputType.number
                  : TextInputType.text,
              onSubmitted: (_) => _save(),
              decoration: InputDecoration(
                hintText: "اكتب أو امسح الـ ${widget.label}",
                suffixIcon: IconButton(
                  onPressed: _isSaving ? null : _scan,
                  icon: const Icon(
                    Icons.qr_code_scanner_rounded,
                    color: _Palette.primary,
                  ),
                ),
                filled: true,
                fillColor: _Palette.bg,
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(
                    color: isEmptyInput ? _Palette.danger : _Palette.border,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(
                    color: _Palette.primary,
                    width: 1.4,
                  ),
                ),
              ),
            )
          : SelectableText(
              _value.isEmpty ? "لا توجد قيمة" : _value,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                letterSpacing: 1,
              ),
            ),
      actions: _isEditing
          ? [
              TextButton(
                onPressed: _isSaving ? null : _cancelEdit,
                child: const Text("إلغاء"),
              ),
              ElevatedButton(
                onPressed: (_isSaving || isEmptyInput) ? null : _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _Palette.primary,
                  foregroundColor: Colors.white,
                ),
                child: _isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Text("حفظ"),
              ),
            ]
          : [TextButton(onPressed: Get.back, child: const Text("إغلاق"))],
    );
  }
}

/// -------- أيقونة حالة (منجز/غير منجز) — قابلة للضغط اختياريًا --------
class _StatusIcon extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool done;
  final VoidCallback? onTap;
  final String? tooltip;

  const _StatusIcon({
    required this.icon,
    required this.label,
    required this.done,
    this.onTap,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    final color = done ? _Palette.success : _Palette.danger;
    final bg = done ? _Palette.successSoft : _Palette.dangerSoft;

    final button = InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(14),
          // ناقص + قابل للضغط → إطار أحمر واضح
          border: (!done && onTap != null)
              ? Border.all(color: _Palette.danger, width: 1.6)
              : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );

    if (tooltip == null) return button;
    return Tooltip(message: tooltip!, child: button);
  }
}

/// -------- شارة الكمية --------
class _QtyBadge extends StatelessWidget {
  final int qty;

  const _QtyBadge({required this.qty});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: _Palette.primarySoft,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            "QTY",
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w700,
              color: _Palette.primary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            "$qty",
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: _Palette.primary,
            ),
          ),
        ],
      ),
    );
  }
}

/// -------- معرض صور كامل الشاشة: تقليب بين الصور + زوم وتدوير بإصبعين --------
class _ImageGalleryViewer extends StatefulWidget {
  final List<String> imageUrls;
  final int initialIndex;
  final String heroTagPrefix;

  const _ImageGalleryViewer({
    required this.imageUrls,
    this.initialIndex = 0,
    required this.heroTagPrefix,
  });

  @override
  State<_ImageGalleryViewer> createState() => _ImageGalleryViewerState();
}

class _ImageGalleryViewerState extends State<_ImageGalleryViewer> {
  late final PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: _currentIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        foregroundColor: Colors.white,
        title: Text(
          "${_currentIndex + 1} / ${widget.imageUrls.length}",
          style: const TextStyle(fontSize: 14),
        ),
      ),
      body: PhotoViewGallery.builder(
        itemCount: widget.imageUrls.length,
        pageController: _pageController,
        onPageChanged: (index) => setState(() => _currentIndex = index),
        backgroundDecoration: const BoxDecoration(color: Colors.black),
        builder: (context, index) {
          return PhotoViewGalleryPageOptions(
            imageProvider: NetworkImage(widget.imageUrls[index]),
            minScale: PhotoViewComputedScale.contained,
            maxScale: PhotoViewComputedScale.covered * 4,
            initialScale: PhotoViewComputedScale.contained,
            // بيفعّل التدوير بإصبعين (pinch + twist) على كل صورة.
            heroAttributes: index == widget.initialIndex
                ? PhotoViewHeroAttributes(tag: widget.heroTagPrefix)
                : null,
          );
        },
        loadingBuilder: (context, event) =>
            const Center(child: CircularProgressIndicator(color: Colors.white)),
      ),
    );
  }
}

class _EditUpcDialog extends StatefulWidget {
  final String initialUpc;
  final Future<bool> Function(String upc) onSave;

  const _EditUpcDialog({required this.initialUpc, required this.onSave});

  @override
  State<_EditUpcDialog> createState() => _EditUpcDialogState();
}

class _EditUpcDialogState extends State<_EditUpcDialog> {
  late final TextEditingController _upcController;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _upcController = TextEditingController(text: widget.initialUpc);
    _upcController.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _upcController.dispose();
    super.dispose();
  }

  Future<void> _scan() async {
    final code = await Get.to<String>(() => const BarcodeScannerView());
    if (code != null && code.isNotEmpty) _upcController.text = code;
  }

  Future<void> _handleSave() async {
    final upc = _upcController.text.trim();
    if (upc.isEmpty || _isSaving) return;

    setState(() => _isSaving = true);
    final ok = await widget.onSave(upc);
    if (!mounted) return;
    setState(() => _isSaving = false);

    if (ok) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isEmpty = _upcController.text.trim().isEmpty;

    return GetBuilder<InventoryController>(
      builder: (controller) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Icon(Icons.qr_code_rounded, color: _Palette.primary),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      "تعديل UPC",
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
              const SizedBox(height: 16),
              TextField(
                controller: _upcController,
                enabled: !_isSaving,
                autofocus: true,
                keyboardType: TextInputType.number,
                onSubmitted: (_) => _handleSave(),
                decoration: InputDecoration(
                  hintText: "اكتب أو امسح الـ UPC",
                  prefixIcon: const Icon(Icons.qr_code_rounded),
                  suffixIcon: IconButton(
                    onPressed: _isSaving ? null : _scan,
                    icon: const Icon(
                      Icons.qr_code_scanner_rounded,
                      color: _Palette.primary,
                    ),
                  ),
                  filled: true,
                  fillColor: _Palette.bg,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(
                      color: isEmpty ? _Palette.danger : _Palette.border,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(
                      color: _Palette.primary,
                      width: 1.4,
                    ),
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
                    child: ElevatedButton(
                      onPressed: (_isSaving || isEmpty) ? null : _handleSave,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _Palette.primary,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: _isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Text(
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
    );
  }
}
