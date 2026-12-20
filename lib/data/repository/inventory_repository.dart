import 'dart:io';

import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:photo_gallery/data/api/api_methods.dart';
import 'package:photo_gallery/main.dart';
import 'package:photo_gallery/models/ItemResponseModel.dart';
import 'package:photo_gallery/models/inventoryModel.dart';

class InventoryRepository {
  Dio _dio = DioClient().dio;

  Future<Either<String, List<InventoryModel>>> getInvByBusiness(
    int businessId,
  ) async {
    try {
      final response = await _dio.get(
        '/Inventory/GetAllInventory/${businessId}',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );

      var listInv = (response.data as List)
          .map((e) => InventoryModel.fromJson(e))
          .toList();

      return Right(listInv);
    } on DioException catch (e) {
      return Left(e.toString());
    }
  }

  Future<Either<String, List<InventoryModel>>> getComplatedInv(
    int businessId,
  ) async {
    try {
      final response = await _dio.get(
        '/Inventory/GetAllWhereReadyToPublish/${businessId}',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );

      var listInv = (response.data as List)
          .map((e) => InventoryModel.fromJson(e))
          .toList();

      return Right(listInv);
    } on DioException catch (e) {
      return Left(e.toString());
    }
  }

  Future<Either<String, List<InventoryModel>>> getUnderProccesInv(
    int businessId,
  ) async {
    try {
      final response = await _dio.get(
        '/Inventory/${businessId}',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );

      var listInv = (response.data as List)
          .map((e) => InventoryModel.fromJson(e))
          .toList();

      return Right(listInv);
    } on DioException catch (e) {
      return Left(e.toString());
    }
  }

  Future<Either<String, InventoryModel>> changeInvItemQty(
    int invId,
    int qty,
  ) async {
    try {
      final response = await _dio.put(
        '/Inventory/ChangeQty/${invId}/${qty}',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );

      var Inv = InventoryModel.fromJson(response.data);

      return Right(Inv);
    } on DioException catch (e) {
      return Left(e.toString());
    }
  }

 Future<Either<String, List<CategoryModel>>> getAllCategories(
  int businessId,
) async {
  try {
    final response = await _dio.get(
      '/Category/$businessId',
      options: Options(
        headers: {'Authorization': 'Bearer $token'},
      ),
    );

    final categories = (response.data as List)
        .map((el) => BusinessCategoryModel.fromJson(el))
        .toList();

    return Right(categories.length > 0
        ? categories.map((e) => e.category!).toList()
        : []);
  } on DioException catch (e) {
    return Left(e.toString());
  } catch (e) {
    return Left(e.toString());
  }
}

  Future<Either<String, List<PlatformModel>>> getAllPlatforms(
    int businessId,
  ) async {
    try {
      final response = await _dio.get(
        '/Platform/${businessId}',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      var platforms = (response.data as List)
          .map((el) => PlatformModel.fromJson(el))
          .toList();

      return Right(platforms);
    } on DioException catch (e) {
      return Left(e.toString());
    }
  }

  Future<Either<String, List<ItemResponseModel>>> getAllItems(
    int businessId,
  ) async {
    try {
      final response = await _dio.get(
        '/Item/GetAllItems/${businessId}',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      var platforms = (response.data as List)
          .map((el) => ItemResponseModel.fromJson(el))
          .toList();

      return Right(platforms);
    } on DioException catch (e) {
      return Left(e.toString());
    }
  }

  Future<Either<String, List<ItemResponseModel>>> getAllUnderProccessItems(
    int businessId,
  ) async {
    try {
      final response = await _dio.get(
        '/Item/GetAllUndeProccessItems/${businessId}',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      var platforms = (response.data as List)
          .map((el) => ItemResponseModel.fromJson(el))
          .toList();

      return Right(platforms);
    } on DioException catch (e) {
      return Left(e.toString());
    }
  }

  Future<Either<String, List<ItemResponseModel>>> getAllComplatedItems(
    int businessId,
  ) async {
    try {
      final response = await _dio.get(
        '/Item/${businessId}',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      var platforms = (response.data as List)
          .map((el) => ItemResponseModel.fromJson(el))
          .toList();

      return Right(platforms);
    } on DioException catch (e) {
      return Left(e.toString());
    }
  }

  Future<Either<String, List<SizeModel>>> getAllSizes() async {
    try {
      final response = await _dio.get(
        '/Size',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      final sizes = (response.data as List)
          .map((el) => SizeModel.fromJson(Map<String, dynamic>.from(el)))
          .where((s) => s.visible)
          .toList();

      return Right(sizes);
    } on DioException catch (e) {
      return Left(e.toString());
    }
  }

  Future<Either<String, List<ItemConditionModel>>> getAllConditions() async {
    try {
      final response = await _dio.get(
        '/ItemCondition',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      var categories = (response.data as List)
          .map((el) => ItemConditionModel.fromJson(el))
          .toList();

      return Right(categories);
    } on DioException catch (e) {
      return Left(e.toString());
    }
  }

  //////////////////////
  ///
  Future<Either<String, List<String>>> uploadInventoryImages(
    List<File> images,
  ) async {
    try {
      final formData = FormData();

      // ⚠️ اسم الحقل لازم يكون "Images" بالضبط عشان يطابق ImagesForm بالباك اند
      for (final file in images) {
        formData.files.add(
          MapEntry(
            'Images',
            await MultipartFile.fromFile(
              file.path,
              filename: file.path.split('/').last,
            ),
          ),
        );
      }

      // TODO: عدّل المسار حسب الـ base URL الفعلي عندك (Controller route)
      final response = await _dio.post(
        '/inventory/UploadImagesToCloudinary',
        data: formData,
      );

      final urls = (response.data as List).map((e) => e.toString()).toList();

      return Right(urls);
    } catch (e) {
      return Left(e.toString());
    }
  }

  /// يحدّث بيانات العنصر (فئة، حالة، وصف، تفاصيل، سعرين، صور جديدة)
  Future<Either<String, InventoryModel>> updateInventoryItem({
    required int inventoryId,
    int? categoryId,
    int? itemConditionId,
    String? description,
    String? details,
    double? itemPrice,
    String? brand,
    double? warehousePrice,
    List<String>? imageUrls,
    int? platformId,
    int? qty,
    String? size,
    int? sizeId,
  }) async {
    try {
      final body = {
        if (sizeId != null) 'sizeId': sizeId,
        if (categoryId != null) 'categoryId': categoryId,
        if (brand != null) 'brand': brand,
        if (itemConditionId != null) 'itemConditionId': itemConditionId,
        if (description != null) 'description': description,
        if (details != null) 'details': details,
        if (qty != null) 'qty': qty,
        if (size != null) 'size': size,
        if (itemPrice != null) 'itemPrice': itemPrice,
        if (warehousePrice != null) 'warehousePrice': warehousePrice,
        if (imageUrls != null && imageUrls.isNotEmpty) 'imageUrls': imageUrls,
      };

      // TODO: عدّل المسار حسب الـ base URL والـ endpoint الفعلي عندك
      final response = await _dio.put('/inventory/$inventoryId', data: body);

      return Right(InventoryModel.fromJson(response.data));
    } catch (e) {
      return Left(e.toString());
    }
  }

  Future<Either<String, Map<String, dynamic>>> searchAboutItem(
    String value, {
    required bool isUpc,
  }) async {
    try {
      final response = await _dio.get(
        // encodeComponent عشان الـ SKU ممكن يكون فيه مسافات أو "/"
        '/Item/SearchAboutItem/${Uri.encodeComponent(value.trim())}',
        queryParameters: {'IsUpc': isUpc},
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      var result = response.data;

      return Right(result);
    } on DioException catch (e) {
      return Left(e.toString());
    }
  }

  Future<Either<String, Map<String, dynamic>>> updateItemInServer({
    required int itemId,
    String? itemDescription,
    String? itemDetails,
    String? upc,
    int? businessId,
    int? categoryId,
    int? platformId,
    int? unitId,
    double? unitValue,
    int? colorId,
    int? sizeId,
    int? currencyId,
    int? brandId,
    double? height,
    double? width,
    double? length,
    required double basePrice,
    int? itemConditionId,
    String? sku,
    String? invPrice,
    int? qty,
    String? size,
    String? brand,
  }) async {
    try {
      final response = await _dio.put(
        '/Item/$itemId',
        data: {
          'itemDescription': itemDescription,
          'itemDetails': itemDetails,
          'upc': upc,
          'sku': sku,
          'businessId': businessId,
          'categoryId': categoryId,
          'platformId': platformId,
          'basePrice': basePrice,
          'itemConditionId': itemConditionId,
          'invPrice': invPrice,
          'qty': qty,
          if (size != null) 'size': size,
          if (sizeId != null) 'sizeId': sizeId,
          if (brand != null) 'brand': brand,
        },
      );

      return Right(response.data as Map<String, dynamic>);
    } catch (e) {
      return Left(e.toString());
    }
  }

  Future<Either<String, Map<String, dynamic>>> createServerFolder({
    required bool addToItemAndInventory,
    String? upc,
    int? itemId, // <-- جديد
  }) async {
    try {
      final response = await _dio.post(
        '/ImageUploader/CreateFolder',
        data: {
          'AddToItemAndInventory': addToItemAndInventory,
          'Upc': upc,
          'ItemId': itemId, // <-- جديد
        },
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      return Right(response.data);
    } catch (e) {
      return Left(e.toString());
    }
  }

  Future<Either<String, Map<String, dynamic>>> AddToInventory({
    int? itemId,
    int? businessId, // <-- جديد
  }) async {
    try {
      final response = await _dio.post(
        '/Item/AddItemToInv/$itemId/$businessId',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      return Right(response.data);
    } catch (e) {
      return Left(e.toString());
    }
  }

  Future<Either<String, Map<String, dynamic>>> updateUpc({
    int? itemId,
    String? upc, // <-- جديد
  }) async {
    try {
      final response = await _dio.post(
        '/Item/UpdateUpc',
        data: {'itemId': itemId, 'upc': upc},
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      return Right(response.data);
    } catch (e) {
      return Left(e.toString());
    }
  }

  /// PUT /Item/updateUpcSku — الـ API بيكتب الـ SKU والـ UPC مع بعض،
  /// فلازم نبعت القيمتين (القيمة اللي ما تغيرت نبعتها زي ما هي).
  Future<Either<String, dynamic>> updateUpcSku({
    required int itemId,
    String? sku,
    String? upc,
  }) async {
    try {
      final response = await _dio.put(
        '/Item/updateUpcSku',
        data: {'itemId': itemId, 'sku': sku, 'upc': upc},
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      return Right(response.data);
    } catch (e) {
      return Left(e.toString());
    }
  }

  Future<Either<String, Map<String, dynamic>>> deleteItem({
    int? itemId,
    String? upc, // <-- جديد
  }) async {
    try {
      final response = await _dio.delete(
        '/Item/$itemId',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      return Right(response.data);
    } catch (e) {
      return Left(e.toString());
    }
  }

  Future<Either<String, List<Map<String, dynamic>>>> deleteImage({
    int? imageId,
  }) async {
    try {
      final response = await _dio.put(
        '/Item/DeleteImages',
        data: {
          'imagesIds': [imageId],
        },
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );

      final List<Map<String, dynamic>> images = (response.data as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();

      return Right(images);
    } catch (e) {
      print('❌ Delete Image Error: $e');
      return Left(e.toString());
    }
  }

  /// حذف صورة مرفوعة على السيرفر (ImageUploader → DELETE /{imageId})
  /// بتمسحها من Cloudinary ومن الداتابيز.
  Future<Either<String, bool>> deleteUploadedImage(int imageId) async {
    try {
      await _dio.delete(
        '/ImageUploader/$imageId',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      return const Right(true);
    } on DioException catch (e) {
      final data = e.response?.data;
      return Left(data is String && data.isNotEmpty ? data : e.toString());
    } catch (e) {
      return Left(e.toString());
    }
  }

  Future<Either<String, bool>> deleteInventoryItem({
    required int inventoryId,
  }) async {
    try {
      final response = await _dio.delete(
        '/inventory/$inventoryId',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );

      return Right(response.statusCode == 200 || response.statusCode == 204);
    } on DioException catch (e) {
      return Left(e.response?.data?.toString() ?? e.toString());
    } catch (e) {
      return Left(e.toString());
    }
  }
}
