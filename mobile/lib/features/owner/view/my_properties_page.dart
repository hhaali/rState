import 'package:flutter/material.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/network/endpoints.dart';
import '../../listings/models/property.dart';
import 'add_property_page.dart';
import '../../listings/view/widgets/property_card.dart';

/// Owner properties page
class MyPropertiesPage extends StatefulWidget {
  const MyPropertiesPage({super.key});

  @override
  State<MyPropertiesPage> createState() => _MyPropertiesPageState();
}

class _MyPropertiesPageState extends State<MyPropertiesPage> {
  late Future<List<Property>> _future;

  @override
  void initState() {
    super.initState();
    _future = _loadMyProperties();
  }

  Future<List<Property>> _loadMyProperties() async {
    final res = await DioClient.instance.dio
        .get(Api.listings, queryParameters: {'mine': '1'});
    final data = res.data as Map<String, dynamic>?;
    final List items = (data?['results'] as List?) ?? [];
    return items
        .map((e) => Property.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> _refresh() async {
    final future = _loadMyProperties();
    setState(() {
      _future = future;
    });
    await future;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Properties')),
      body: FutureBuilder<List<Property>>(
        future: _future,
        builder: (c, s) {
          if (s.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (s.hasError) {
            return Center(child: Text('Error: ${s.error}'));
          }

          final items = s.data ?? [];
          return RefreshIndicator(
            onRefresh: _refresh,
            child: items.isEmpty
                ? ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      const Text('You have no properties'),
                      const SizedBox(height: 12),
                      _addButton(context)
                    ],
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: items.length,
                    itemBuilder: (_, i) {
                      final prop = items[i];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            PropertyCard(property: prop),
                            const SizedBox(height: 8),
                            Row(children: [
                              ElevatedButton.icon(
                                onPressed: () async {
                                  final edited =
                                      await Navigator.of(context).push<bool>(
                                    MaterialPageRoute(
                                        builder: (_) =>
                                            AddPropertyPage(property: prop)),
                                  );
                                  if (edited == true && context.mounted) {
                                    _refresh();
                                  }
                                },
                                icon: const Icon(Icons.edit),
                                label: const Text('Edit'),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    const Text('Published'),
                                    const SizedBox(width: 8),
                                    Switch(
                                      value: prop.isPublished,
                                      onChanged: (v) async {
                                        try {
                                          await DioClient.instance.dio.patch(
                                              '${Api.listings}${prop.id}/',
                                              data: {'is_published': v});
                                          _refresh();
                                        } catch (e) {
                                          if (context.mounted) {
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(SnackBar(
                                                    content: Text(
                                                        'Update failed: $e')));
                                          }
                                        }
                                      },
                                    )
                                  ],
                                ),
                              )
                            ])
                          ],
                        ),
                      );
                    },
                  ),
          );
        },
      ),
      floatingActionButton: _addButton(context),
    );
  }

  Widget _addButton(BuildContext context) {
    return FloatingActionButton.extended(
      onPressed: () async {
        final created = await Navigator.of(context).push<bool>(
          MaterialPageRoute(builder: (_) => const AddPropertyPage()),
        );
        if (created == true && context.mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text('Property added')));
          _refresh();
        }
      },
      icon: const Icon(Icons.add),
      label: const Text('Add property'),
    );
  }
}
