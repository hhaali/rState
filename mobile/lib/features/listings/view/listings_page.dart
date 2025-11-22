import 'package:flutter/material.dart';
import '../../../core/network/dio_client.dart';
import '../../../services/lookups_service.dart';
import '../../../services/listings_service.dart';
import '../models/property_category.dart';

import '../models/property.dart';
import './widgets/property_card.dart';

class ListingsPage extends StatefulWidget {
  const ListingsPage({super.key});
  @override
  State<ListingsPage> createState() => _ListingsPageState();
}

class _ListingsPageState extends State<ListingsPage> {
  late final LookupsService lookups;
  late final ListingsService listings;

  bool selectedRent = false;
  bool selectedSale = false;

  List<PropertyCategoryModel> cats = [];
  String? selectedSlug;
  Future<List<Property>>? future;

  @override
  void initState() {
    super.initState();

    final dio = DioClient.instance.dio;
    lookups = LookupsService(dio);
    listings = ListingsService(dio);

    lookups.categories().then((c) {
      if (!mounted) return;
      setState(() {
        cats = c;
      });
    });
    _reload();
  }

  void _reload() {
    final next = listings.fetch(
      categorySlug: selectedSlug,
      forRent: selectedRent ? true : null,
      forSale: selectedSale ? true : null,
    ); // do this outside
    setState(() {
      future = next; // <-- synchronous; setState callback returns void
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Discover Properties')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                FilterChip(
                  label: const Text('Rent'),
                  selected: selectedRent,
                  onSelected: (v) {
                    setState(() {
                      selectedRent = v;
                      _reload();
                    });
                  },
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: const Text('Buy'),
                  selected: selectedSale,
                  onSelected: (v) {
                    setState(() {
                      selectedSale = v;
                      _reload();
                    });
                  },
                ),
              ],
            ),
          ),
          if (cats.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('All'),
                    selected: selectedSlug == null,
                    onSelected: (_) {
                      setState(() {
                        selectedSlug = null;
                        _reload();
                      });
                    },
                  ),
                  ...cats.map((cat) => ChoiceChip(
                        label: Text(cat.name),
                        selected: selectedSlug == cat.slug,
                        onSelected: (_) {
                          setState(() {
                            selectedSlug = cat.slug;
                            _reload();
                          });
                        },
                      )),
                ],
              ),
            ),
          Expanded(
            child: FutureBuilder<List<Property>>(
              future: future,
              builder: (c, s) {
                if (s.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (s.hasError) {
                  return Center(child: Text('Error: ${s.error}'));
                }
                final items = s.data ?? [];
                if (items.isEmpty) {
                  return const Center(child: Text('No properties found'));
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: items.length,
                  itemBuilder: (_, i) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: PropertyCard(property: items[i]),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
