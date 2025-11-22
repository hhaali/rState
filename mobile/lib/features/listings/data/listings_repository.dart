import '../../../core/network/dio_client.dart';
import '../models/property.dart';

class Paged<T> {
  final List<T> items;
  final int? nextPage;
  Paged(this.items, this.nextPage);
}

class ListingsRepository {
  final _dio = DioClient.instance.dio;

  Future<Paged<Property>> fetchProperties({
    int page = 1,
    int pageSize = 10,
    String? city,
    String? neighborhood,
    List<int>? amenityIds,
    String? search,
    double? minPrice,
    double? maxPrice,
  }) async {
    final query = <String, dynamic>{
      'page': page,
      'page_size': pageSize,
      if (city?.isNotEmpty == true) 'city': city,
      if (neighborhood?.isNotEmpty == true) 'neighborhood': neighborhood,
      if (amenityIds?.isNotEmpty == true) 'amenities': amenityIds!.join(','),
      if (search?.isNotEmpty == true) 'search': search,
      if (minPrice != null) 'min_price': minPrice,
      if (maxPrice != null) 'max_price': maxPrice,
    };

    final res = await _dio.get('listings/properties/', queryParameters: query);

    if (res.data is List) {
      final items = (res.data as List)
          .map((e) => Property.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      return Paged(items, null);
    } else {
      final map = Map<String, dynamic>.from(res.data as Map);
      final results = (map['results'] as List)
          .map((e) => Property.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      final next = map['next'];
      final nextPage = next == null ? null : page + 1;
      return Paged(results, nextPage);
    }
  }

  Future<List<String>> fetchCities() async {
    final res = await _dio.get('listings/cities/');
    if (res.data is List &&
        (res.data as List).isNotEmpty &&
        (res.data as List).first is String) {
      return (res.data as List).cast<String>();
    }
    return (res.data as List)
        .map((e) =>
            (e as Map<String, dynamic>)['name']?.toString() ?? e.toString())
        .toList();
  }

  Future<List<Map<String, dynamic>>> fetchAmenities() async {
    final res = await _dio.get('listings/amenities/');
    return (res.data as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }
}
