class AmenityModel {
  final int id;
  final String name;

  AmenityModel({
    required this.id,
    required this.name,
  });

  factory AmenityModel.fromJson(Map<String, dynamic> j) => AmenityModel(
        id: j['id'] as int,
        name: (j['name'] ?? '').toString(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
      };
}
