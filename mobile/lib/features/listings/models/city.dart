// Flexible models that work with your current API and future additions.

class CountryModel {
  final int? id; // backend returns this if you expose it
  final String iso2; // e.g., "SA", "EG"
  final String? name; // localized display name from API
  final Map<String, dynamic>? names; // {"en": "...", "ar": "..."}

  CountryModel({
    this.id,
    required this.iso2,
    this.name,
    this.names,
  });

  factory CountryModel.fromJson(Map<String, dynamic> j) {
    return CountryModel(
      id: j['id'] as int?,
      iso2: (j['iso2'] ?? j['code'] ?? j['country_iso2'] ?? '').toString(),
      name: j['name'] as String?,
      names: j['names'] is Map ? Map<String, dynamic>.from(j['names']) : null,
    );
  }

  Map<String, dynamic> toJson() => {
        if (id != null) 'id': id,
        'iso2': iso2,
        if (name != null) 'name': name,
        if (names != null) 'names': names,
      };
}

class CityModel {
  final int id;
  final String name;
  final CountryModel? country; // if backend returns nested country
  final int? countryId; // fallback if backend returns only an id

  CityModel({
    required this.id,
    required this.name,
    this.country,
    this.countryId,
  });

  factory CityModel.fromJson(Map<String, dynamic> j) {
    // Accept multiple shapes: {country: {...}} or {country_id: 1} or {country_iso2: "SA"}
    CountryModel? c;
    if (j['country'] is Map) {
      c = CountryModel.fromJson(Map<String, dynamic>.from(j['country']));
    } else if (j['country_iso2'] != null) {
      c = CountryModel.fromJson({'iso2': j['country_iso2']});
    }

    return CityModel(
      id: j['id'] as int,
      name: (j['name'] ?? '').toString(),
      country: c,
      countryId: j['country_id'] as int?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        if (country != null) 'country': country!.toJson(),
        if (countryId != null) 'country_id': countryId,
      };
}
