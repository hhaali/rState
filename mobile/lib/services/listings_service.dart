// lib/services/listings_service.dart
import 'package:dio/dio.dart';
import '../features/listings/models/property.dart';
import '../core/network/endpoints.dart';

class ListingsService {
  final Dio dio;
  ListingsService(this.dio);

  /// List properties with optional filters.
  Future<List<Property>> fetch({
    String? categorySlug, // e.g. 'flat' | 'villa' | 'office' | 'shop'
    bool? forSale,
    bool? forRent,
    String? search,
  }) async {
    final q = <String, dynamic>{};
    if (categorySlug != null) q['category'] = categorySlug;
    if (forSale != null) q['for_sale'] = forSale.toString();
    if (forRent != null) q['for_rent'] = forRent.toString();
    if (search != null && search.isNotEmpty) q['search'] = search;

    // No leading slash, Api.listings should be 'listings/properties/'
    final res = await dio.get(Api.listings, queryParameters: q);
    final data = res.data;
    final List list = data is List ? data : (data['results'] ?? []);
    return list
        .map((e) => Property.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  /// Get one property by ID.
  Future<Property> getById(int id) async {
    final res = await dio.get('${Api.listings}$id/'); // <-- this is the line
    final map = Map<String, dynamic>.from(res.data as Map);
    return Property.fromJson(map);
  }

  /// Fetch multiple properties by IDs (uses id__in server filter).
  Future<List<Property>> fetchByIds(List<int> ids) async {
    if (ids.isEmpty) return [];
    final res = await dio.get(
      Api.listings,
      queryParameters: {'id__in': ids.join(',')},
    );
    final List list =
        res.data is List ? res.data as List : (res.data['results'] ?? []);
    return list
        .map((e) => Property.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }
}
