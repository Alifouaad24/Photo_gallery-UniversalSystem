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
  final bool itemTitle;
  final bool itemDescr;

  const BioRequirements({
    required this.size,
    required this.brand,
    required this.platform,
    required this.category,
    required this.itemCondition,
    required this.itemTitle,
    required this.itemDescr,
  });

  static const sizeKey = 'bio_required_size';
  static const brandKey = 'bio_required_brand';
  static const platformKey = 'bio_required_platform';
  static const categoryKey = 'bio_required_category';
  static const conditionKey = 'bio_required_condition';
  static const titleKey = 'bio_required_title';
  static const descrKey = 'bio_required_descr';

  /// القيم الافتراضية حسب نوع مفتاح المنتج:
  /// UPC → Brand + Platform + Condition مفعّلة.
  /// SKU → Size مفعّل.
  /// Category تبقى إجبارية دايمًا (نفس السلوك القديم).
  /// Title + Description مفعّلة بوضع UPC (نفس السلوك القديم).
  static bool defaultFor(String key, {required bool isSku}) {
    switch (key) {
      case categoryKey:
        return true;
      case sizeKey:
        return isSku;
      case brandKey:
      case platformKey:
      case conditionKey:
      case titleKey:
      case descrKey:
        return !isSku;
      default:
        return false;
    }
  }

  /// مفتاح التخزين الفعلي: كل وضع (UPC / SKU) له إعداداته الخاصة
  static String storageKey(String key, {required bool isSku}) =>
      '${key}_${isSku ? 'sku' : 'upc'}';

  /// قراءة الإعدادات الحالية من التخزين
  static BioRequirements current({required bool isSku}) {
    final s = Get.find<StorageLocalService>();
    bool read(String key) =>
        s.readBool(storageKey(key, isSku: isSku)) ??
        defaultFor(key, isSku: isSku);
    return BioRequirements(
      size: read(sizeKey),
      brand: read(brandKey),
      platform: read(platformKey),
      category: read(categoryKey),
      itemCondition: read(conditionKey),
      itemTitle: read(titleKey),
      itemDescr: read(descrKey),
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

  /// نوع مفتاح المنتج يتحدد تلقائيًا من اسم البزنس:
  /// Duty → UPC، أي بزنس ثاني → SKU
  static String productKeyForBusiness(String? businessName) =>
      (businessName ?? '').trim().toLowerCase() == 'duty' ? 'upc' : 'sku';

  /// يحفظ نوع المفتاح حسب البزنس، ويحدّث شاشة الإعدادات لو مفتوحة
  /// (حقول الـ BIO تتبدل تلقائيًا حسب الوضع الجديد).
  static void applyBusiness(String? businessName) {
    final key = productKeyForBusiness(businessName);
    Get.find<StorageLocalService>().writeString('product_key', key);
    if (Get.isRegistered<SettingsController>()) {
      Get.find<SettingsController>().reload();
    }
  }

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
    reload();
  }

  /// قراءة القيم المحفوظة (نوع المفتاح + الحقول + حقول الـ BIO حسب الوضع)
  void reload() {
    productKey = productKeyForBusiness(
      storageService.readString('business_Name'),
    );
    storageService.writeString('product_key', productKey);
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
      BioRequirements.titleKey: req.itemTitle,
      BioRequirements.descrKey: req.itemDescr,
    };
  }

  // تفعيل/إلغاء حقل إجباري بالـ BIO
  void setBioRequired(String key, bool value) {
    bioRequired[key] = value;
    storageService.writeBool(
      BioRequirements.storageKey(key, isSku: _isSku),
      value,
    );
    update();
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
