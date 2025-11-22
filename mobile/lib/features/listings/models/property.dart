class Property {
  final int id;
  final String title;
  final String? description;

  final bool isForSale;
  final bool isForRent;
  final double? salePrice;
  final double? rentPrice;
  final String? rentFrequency; // e.g. 'monthly'

  final String? propertyType; // 'rent' or 'sale'
  final String? category; // category name or label
  final int? categoryId;

  final int bedrooms;
  final int bathrooms;
  final int areaSqm;

  final String? country;
  final String? city;
  final String? neighborhood;

  final String? exactAddress;
  final double? latitude;
  final double? longitude;

  final String? coverImageUrl;
  final List<String> gallery;

  final bool isPublished;
  final bool isVerified;
  final String? status;

  final DateTime? publishedAt;
  final DateTime? createdAt;

  Property({
    required this.id,
    required this.title,
    this.description,
    required this.isForSale,
    required this.isForRent,
    this.salePrice,
    this.rentPrice,
    this.rentFrequency,
    this.propertyType,
    this.category,
    this.categoryId,
    required this.bedrooms,
    required this.bathrooms,
    required this.areaSqm,
    this.country,
    this.city,
    this.neighborhood,
    this.exactAddress,
    this.latitude,
    this.longitude,
    this.coverImageUrl,
    required this.gallery,
    required this.isPublished,
    required this.isVerified,
    this.status,
    this.publishedAt,
    this.createdAt,
  });

  // ---- Helpers (robust casting) ----
  static String? _stringishUrl(dynamic v) {
    if (v == null) return null;
    if (v is String) return v;
    if (v is Map && v['url'] is String) return v['url'] as String;
    return null;
  }

  static String? _str(dynamic v) {
    if (v == null) return null;
    if (v is String) return v;
    if (v is num) return v.toString();
    if (v is bool) return v ? 'true' : 'false';
    if (v is Map) {
      // prefer human-readable fields
      if (v['name'] is String) return v['name'] as String;
      if (v['label'] is String) return v['label'] as String;
      if (v['code'] is String) return v['code'] as String;
      if (v['title'] is String) return v['title'] as String;
      if (v['id'] != null) return v['id'].toString();
      return v.toString();
    }
    return v.toString();
  }

  static double? _numToDouble(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString());
  }

  static int _intish(dynamic v, {int fallback = 0}) {
    if (v is num) return v.toInt();
    final p = int.tryParse(v?.toString() ?? '');
    return p ?? fallback;
  }

  static DateTime? _date(dynamic v) {
    if (v == null) return null;
    if (v is String) return DateTime.tryParse(v);
    if (v is num) {
      final n = v.toInt();
      // heuristic: 13 digits = ms, 10 digits = s
      if (n > 1e12) return DateTime.fromMillisecondsSinceEpoch(n);
      if (n > 1e9) return DateTime.fromMillisecondsSinceEpoch(n * 1000);
    }
    return null;
  }

  factory Property.fromJson(Map<String, dynamic> j) {
    // rent_frequency can be "monthly", {id,code,name}, or even numbers
    final rf = j['rent_frequency'];
    final String? rfStr = (rf is Map)
        ? (_str(rf)) // will prefer code/name/label
        : _str(rf);

    // images can be ["..."] or [{url:"..."}, ...]
    final List<dynamic> imgsRaw = (j['images'] as List?) ?? const [];
    final List<String> imgs = imgsRaw
        .map((e) {
          if (e is String) return e;
          if (e is Map && e['url'] is String) return e['url'] as String;
          return '';
        })
        .where((s) => s.isNotEmpty)
        .toList();

    return Property(
      id: _intish(j['id']),
      title: (j['title'] ?? '') as String,
      description: _str(j['description']),
      isForSale: (j['is_for_sale'] ?? false) as bool,
      isForRent: (j['is_for_rent'] ?? false) as bool,
      salePrice: _numToDouble(j['sale_price']),
      rentPrice: _numToDouble(j['rent_price']),
      rentFrequency: rfStr,
      propertyType: _str(j['property_type']),
      category: _str(j['category']),
      categoryId: (j['category_id'] is num)
          ? (j['category_id'] as num).toInt()
          : int.tryParse('${j['category_id'] ?? ''}'),
      bedrooms: _intish(j['bedrooms']),
      bathrooms: _intish(j['bathrooms']),
      areaSqm: _intish(j['area_sqm']),
      country: _str(j['country']),
      city: _str(j['city']),
      neighborhood: _str(j['neighborhood']),
      exactAddress: _str(j['exact_address']),
      latitude: _numToDouble(j['latitude']),
      longitude: _numToDouble(j['longitude']),
      coverImageUrl: _stringishUrl(j['cover_image']),
      gallery: imgs,
      isPublished: (j['is_published'] ?? false) as bool,
      isVerified: (j['is_verified'] ?? false) as bool,
      status: _str(j['status']),
      publishedAt: _date(j['published_at']),
      createdAt: _date(j['created_at']),
    );
  }

  String priceLabel() {
    if (isForSale && salePrice != null) {
      return "EGP ${salePrice!.toStringAsFixed(0)}";
    }
    if (isForRent && rentPrice != null) {
      final f = rentFrequency ?? 'monthly';
      return "EGP ${rentPrice!.toStringAsFixed(0)} / $f";
    }
    return "Ask for price";
  }
}
