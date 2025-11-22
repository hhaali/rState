class PropertyCategoryModel {
  final int id;
  final String slug;
  final String name; // localized
  final int sortOrder;
  final bool isActive;

  PropertyCategoryModel({
    required this.id,
    required this.slug,
    required this.name,
    required this.sortOrder,
    required this.isActive,
  });

  factory PropertyCategoryModel.fromJson(Map<String, dynamic> j) => PropertyCategoryModel(
        id: j['id'],
        slug: j['slug'],
        name: j['name'] ?? j['slug'],
        sortOrder: j['sort_order'] ?? 0,
        isActive: j['is_active'] ?? true,
      );
}
