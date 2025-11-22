import 'package:dio/dio.dart';
import '../features/listings/models/property_category.dart';
import '../features/listings/models/city.dart';
import '../features/listings/models/amenity.dart';

class LookupsService {
  final Dio dio;
  LookupsService(this.dio);

  Future<List<PropertyCategoryModel>> categories() async {
    // NOTE: no leading slash + no "/api" here, because Env.baseUrl already has /api
    final res = await dio.get('listings/categories/');
    final data = res.data;
    final list = (data is List ? data : (data['results'] ?? [])) as List;
    final items = list
        .map((j) =>
            PropertyCategoryModel.fromJson(Map<String, dynamic>.from(j as Map)))
        .toList();
    items.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return items.where((c) => c.isActive).toList();
  }

  Future<List<CityModel>> fetchCities() async {
    final res = await dio
        .get('listings/cities/'); // relative path (baseUrl ends with /api/)
    final data = res.data;
    final list = (data is List ? data : (data['results'] ?? [])) as List;
    return list
        .map((e) => CityModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<List<AmenityModel>> fetchAmenities() async {
    final res = await dio.get('listings/amenities/');
    final data = res.data;
    final list = (data is List ? data : (data['results'] ?? [])) as List;
    return list
        .map((e) => AmenityModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }
}
