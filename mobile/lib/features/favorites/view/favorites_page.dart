import 'package:flutter/material.dart';
import '../../../core/network/dio_client.dart';
import '../../listings/models/property.dart';
import '../../listings/view/widgets/property_card.dart';
import '../../../core/network/endpoints.dart';

class FavoritesPage extends StatefulWidget {
  const FavoritesPage({super.key});

  @override
  State<FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends State<FavoritesPage> {
  late Future<List<Property>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<Property>> _load() async {
    final dio = DioClient.instance.dio;

    // 1) fetch favorites (supports both list and paginated dict)
    final favsRes = await dio.get(Api.favorites);
    final dynamic raw = favsRes.data;

    List<dynamic> favItems;
    if (raw is List) {
      favItems = raw;
    } else if (raw is Map && raw['results'] is List) {
      favItems = raw['results'] as List;
    } else {
      favItems = const [];
    }

    if (favItems.isEmpty) return [];

    // 2) If backend returns nested property objects, use them directly
    final propsFromNested = <Property>[];
    final idsNeedingHydration = <int>[];

    for (final item in favItems) {
      final prop = item['property'];
      if (prop is Map<String, dynamic>) {
        propsFromNested.add(Property.fromJson(prop));
      } else if (prop is Map) {
        // dynamic map case
        propsFromNested.add(Property.fromJson(Map<String, dynamic>.from(prop)));
      } else if (prop is num) {
        idsNeedingHydration.add(prop.toInt());
      } else if (prop is String) {
        final parsed = int.tryParse(prop);
        if (parsed != null) idsNeedingHydration.add(parsed);
      }
    }

    // If all items had nested properties, we’re done
    if (idsNeedingHydration.isEmpty) {
      return propsFromNested;
    }

    // 3) Otherwise hydrate by IDs from /listings/
    final res = await dio.get(
      Api.listings,
      queryParameters: {'id__in': idsNeedingHydration.join(',')},
    );

    final dynamic listRaw = res.data;
    final List<dynamic> list = (listRaw is List)
        ? listRaw
        : (listRaw is Map && listRaw['results'] is List)
            ? listRaw['results'] as List
            : const [];

    final hydrated = list
        .map<Property>((j) => Property.fromJson(j as Map<String, dynamic>))
        .toList();

    return [
      ...propsFromNested,
      ...hydrated.where((p) => !propsFromNested.any((q) => q.id == p.id)),
    ];
  }

  Future<void> _refresh() async {
    setState(() {
      _future = _load();
    });
    await _future;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Saved')),
      body: FutureBuilder<List<Property>>(
        future: _future,
        builder: (_, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final items = snap.data ?? [];
          if (items.isEmpty) {
            return const Center(child: Text('No favorites yet'));
          }
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView.builder(
              itemCount: items.length,
              itemBuilder: (_, i) => PropertyCard(property: items[i]),
            ),
          );
        },
      ),
    );
  }
}
