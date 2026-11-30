import 'package:get/get.dart';
import 'package:photo_gallery/app/services/StorageService.dart';

/// الحقول اللي ممكن نخليها إجبارية بالـ BIO (نفس إعدادات لوحة التحكم على الويب).
/// لو الحقل مفعّل وقيمته فاضية → زر الـ BIO يصير أحمر.
class BioRequirements {
  final bool size;
  final bool brand;
  final bool platform;
  final bool category;
  final bool itemCondition;

  const BioRequirements({
    required this.size,
    required this.brand,
    required this.platform,
    required this.category,
    required this.itemCondition,
  });

  static const sizeKey = 'bio_required_size';
  static const brandKey = 'bio_required_brand';
  static const platformKey = 'bio_required_platform';
  static const categoryKey = 'bio_required_category';
  static const conditionKey = 'bio_required_condition';

  /// القيم الافتراضية تحافظ على السلوك القديم:
  /// Category كانت إجبارية دايمًا، و Platform كانت إجبارية بوضع SKU بس.
  static bool defaultFor(String key, {required bool isSku}) {
    switch (key) {
      case categoryKey:
        return true;
      case platformKey:
        return isSku;
      default:
        return false;
    }
  }

  /// قراءة الإعدادات الحالية من التخزين
  static BioRequirements current({required bool isSku}) {
    final s = Get.find<StorageLocalService>();
    bool read(String key) => s.readBool(key) ?? defaultFor(key, isSku: isSku);
    return BioRequirements(
      size: read(sizeKey),
      brand: read(brandKey),
      platform: read(platformKey),
      category: read(categoryKey),
      itemCondition: read(conditionKey),
    );
  }
}

class SettingsController extends GetxController {
  final StorageLocalService storageService = Get.find<StorageLocalService>();

  // مفاتيح التخزين لإظهار/إخفاء حقول بيانات المنتج
  static const String showSizeKey = 'show_size';
  static const String showConditionKey = 'show_condition';

  /// قراءة الإعدادات من أي مكان (ديالوجات الإضافة والتعديل) بدون
  /// الحاجة لعمل Get.put للكنترولر.
  /// Condition افتراضيًا ظاهر (نفس السلوك القديم)، Size افتراضيًا مخفي.
  static bool get isSizeEnabled =>
      Get.find<StorageLocalService>().readBool(showSizeKey) ?? false;
  static bool get isConditionEnabled =>
      Get.find<StorageLocalService>().readBool(showConditionKey) ?? true;

  // القيمة الحالية لمفتاح المنتج (upc أو sku)
  String productKey = '';
  bool showSize = false;
  bool showCondition = true;

  // حقول الـ BIO الإجبارية (المفتاح = مفتاح التخزين)
  Map<String, bool> bioRequired = {};

  bool get _isSku => productKey.trim().toLowerCase() == 'sku';

  @override
  void onInit() {
    super.onInit();
    // قراءة القيمة المحفوظة عند فتح الشاشة
    productKey = storageService.readString('product_key') ?? '';
    showSize = isSizeEnabled;
    showCondition = isConditionEnabled;
    _loadBioRequired();
    update();
  }

  void _loadBioRequired() {
    final req = BioRequirements.current(isSku: _isSku);
    bioRequired = {
      BioRequirements.sizeKey: req.size,
      BioRequirements.brandKey: req.brand,
      BioRequirements.platformKey: req.platform,
      BioRequirements.categoryKey: req.category,
      BioRequirements.conditionKey: req.itemCondition,
    };
  }

  // تفعيل/إلغاء حقل إجباري بالـ BIO
  void setBioRequired(String key, bool value) {
    bioRequired[key] = value;
    storageService.writeBool(key, value);
    update();
  }

  // تغيير نوع مفتاح المنتج
  void setProductKey(String value) {
    productKey = value;
    storageService.writeString('product_key', value);
    // الافتراضي يعتمد على الوضع (UPC/SKU)، فنعيد القراءة للحقول اللي ما انحفظت
    _loadBioRequired();
    update();
    Get.snackbar(
      'تم الحفظ',
      'نوع مفتاح المنتج: ${value.toUpperCase()}',
      snackPosition: SnackPosition.BOTTOM,
      duration: const Duration(seconds: 2),
    );
  }

  // إظهار/إخفاء حقل Size
  void setShowSize(bool value) {
    showSize = value;
    storageService.writeBool(showSizeKey, value);
    update();
  }

  // إظهار/إخفاء حقل Condition
  void setShowCondition(bool value) {
    showCondition = value;
    storageService.writeBool(showConditionKey, value);
    update();
  }
}
