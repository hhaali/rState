import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:math' as math;

import '../../listings/models/property.dart';
import '../../inquiries/view/inquiry_sheet.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/network/endpoints.dart';
import '../../../core/navigation/auth_required.dart';

class PropertyDetailPage extends StatefulWidget {
  final Property property;
  final bool initialFavorite;
  const PropertyDetailPage({
    super.key,
    required this.property,
    this.initialFavorite = false, // pass true if you already know it's saved
  });

  @override
  State<PropertyDetailPage> createState() => _PropertyDetailPageState();
}

class _PropertyDetailPageState extends State<PropertyDetailPage> {
  bool _isFav = false;
  bool _toggling = false;
  int _currentPage = 0;
  late final PageController _pageController;

  @override
  void initState() {
    super.initState();
    _isFav = widget.initialFavorite;
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  // Compute an OpenStreetMap tile URL for a given lat/lon at zoom.
  // This returns the {z}/{x}/{y}.png tile URL that roughly centers on the
  // coordinate (we take the tile containing the point). It's a lightweight
  // way to show a small static map without pulling in map SDKs or API keys.
  String _tileUrlFor(double lat, double lon, int zoom) {
    final latRad = lat * math.pi / 180.0;
    final n = math.pow(2, zoom);
    final x = ((lon + 180.0) / 360.0 * n).floor();
    final y = ((1.0 -
                (math.log(math.tan(latRad) + (1 / math.cos(latRad))) /
                    math.pi)) /
            2.0 *
            n)
        .floor();
    return 'https://tile.openstreetmap.org/$zoom/$x/$y.png';
  }

  // ...
  Future<void> _toggleFavorite() async {
    if (_toggling) return;
    setState(() => _toggling = true);
    try {
      final p = widget.property;
      final res = await authRequired(
        context,
        () => DioClient.instance.dio
            .post(Api.favoritesToggle, data: {'property_id': p.id}),
        returnTo: '/property/${p.id}',
        snackbar: 'Please sign in to save favorites',
      );

      if (res != null) {
        final status = (res.data is Map) ? res.data['status'] as String? : null;
        final added = status == 'added';
        setState(() => _isFav = added ? true : !_isFav);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(added ? 'Saved' : 'Removed from saved')),
          );
        }
      }
    } finally {
      if (mounted) setState(() => _toggling = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.property;
    final hasCity = (p.city != null && p.city!.isNotEmpty);
    final hasNeighborhood =
        (p.neighborhood != null && p.neighborhood!.isNotEmpty);
    final hasExact = (p.exactAddress != null && p.exactAddress!.isNotEmpty);

    return Scaffold(
      appBar: AppBar(
        title: Text(p.title),
        actions: [
          IconButton(
            onPressed: _toggling ? null : _toggleFavorite,
            icon: _toggling
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(_isFav ? Icons.favorite : Icons.favorite_border),
            tooltip: _isFav ? 'Remove from saved' : 'Save',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            builder: (_) => InquirySheet(propertyId: p.id),
          );
        },
        icon: const Icon(Icons.chat),
        label: const Text('Inquire'),
      ),
      body: ListView(
        children: [
          // 🖼️ Gallery
          Column(
            children: [
              SizedBox(
                height: 240,
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: p.gallery.isEmpty ? 1 : p.gallery.length,
                  onPageChanged: (i) => setState(() => _currentPage = i),
                  itemBuilder: (_, i) {
                    final url =
                        p.gallery.isEmpty ? p.coverImageUrl : p.gallery[i];
                    return url == null
                        ? const Icon(Icons.broken_image, size: 64)
                        : CachedNetworkImage(imageUrl: url, fit: BoxFit.cover);
                  },
                ),
              ),
              const SizedBox(height: 8),
              Builder(
                builder: (_) {
                  final count = p.gallery.isEmpty ? 1 : p.gallery.length;
                  if (count <= 1) return const SizedBox.shrink();
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      count,
                      (i) => AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: _currentPage == i ? 12 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: _currentPage == i
                              ? Colors.blueAccent
                              : Colors.grey[400],
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),

          // 🏷️ Title, Price, Location
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.title, style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 8),
                Text(p.priceLabel(),
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                if (hasCity || hasNeighborhood)
                  Text(
                    '${hasCity ? p.city : ''}${hasCity && hasNeighborhood ? ', ' : ''}${hasNeighborhood ? p.neighborhood : ''}',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                if (hasExact)
                  Text(p.exactAddress!,
                      style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),

          // 🛏️ Property Details
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 16,
              children: [
                Chip(label: Text('${p.bedrooms} bedrooms')),
                Chip(label: Text('${p.bathrooms} bathrooms')),
                Chip(label: Text('${p.areaSqm} sqm')),
                if (p.isVerified)
                  const Chip(
                    avatar: Icon(Icons.verified, color: Colors.green),
                    label: Text('Verified'),
                  ),
                if (p.status != null && p.status!.isNotEmpty)
                  Chip(label: Text('Status: ${p.status}')),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // 🗺️ Map Placeholder
          // 🗺️ Map placeholder + Location details
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 12),
                if (p.latitude != null && p.longitude != null)
                  SizedBox(
                    height: 200,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Builder(builder: (_) {
                            final lat = p.latitude!;
                            final lon = p.longitude!;
                            // choose a tile zoom level that gives a neighborhood view
                            const zoom = 15;
                            final tileUrl = _tileUrlFor(lat, lon, zoom);
                            return CachedNetworkImage(
                              imageUrl: tileUrl,
                              fit: BoxFit.cover,
                              placeholder: (_, __) =>
                                  const ColoredBox(color: Colors.black12),
                              errorWidget: (_, __, ___) =>
                                  const ColoredBox(color: Colors.black12),
                            );
                          }),
                          const Center(
                            child: Icon(Icons.location_on,
                                color: Colors.red, size: 40),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  const SizedBox(
                      height: 200, child: ColoredBox(color: Colors.black12)),
                const SizedBox(height: 12),
                if (hasExact || hasCity || hasNeighborhood)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Location',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Builder(
                        builder: (_) {
                          final sb = StringBuffer();
                          if (hasExact) sb.writeln(p.exactAddress!);
                          if (hasCity) sb.write(p.city);
                          if (hasCity && hasNeighborhood) sb.write(', ');
                          if (hasNeighborhood) sb.write(p.neighborhood);
                          return Text(sb.toString(),
                              style: Theme.of(context).textTheme.bodyMedium);
                        },
                      ),
                      const SizedBox(height: 8),
                    ],
                  ),
                if (p.latitude != null && p.longitude != null)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Coordinates: ${p.latitude}, ${p.longitude}',
                          style: Theme.of(context).textTheme.bodySmall),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          TextButton.icon(
                            onPressed: () async {
                              final messenger = ScaffoldMessenger.of(context);
                              final coords = '${p.latitude},${p.longitude}';
                              await Clipboard.setData(
                                  ClipboardData(text: coords));
                              if (!mounted) return;
                              messenger.showSnackBar(const SnackBar(
                                  content: Text('Coordinates copied')));
                            },
                            icon: const Icon(Icons.copy),
                            label: const Text('Copy coordinates'),
                          ),
                          const SizedBox(width: 8),
                          TextButton.icon(
                            onPressed: () async {
                              final messenger = ScaffoldMessenger.of(context);
                              final uri = Uri.parse(
                                  'https://www.google.com/maps/search/?api=1&query=${p.latitude},${p.longitude}');
                              try {
                                final opened = await launchUrl(uri,
                                    mode: LaunchMode.externalApplication);
                                if (!opened) {
                                  // fallback: copy to clipboard
                                  await Clipboard.setData(
                                      ClipboardData(text: uri.toString()));
                                  if (!mounted) return;
                                  messenger.showSnackBar(const SnackBar(
                                      content: Text(
                                          'Could not open maps app — link copied')));
                                }
                              } catch (e) {
                                await Clipboard.setData(
                                    ClipboardData(text: uri.toString()));
                                if (!mounted) return;
                                messenger.showSnackBar(const SnackBar(
                                    content: Text(
                                        'Could not open maps — link copied')));
                              }
                            },
                            icon: const Icon(Icons.map),
                            label: const Text('Open in maps'),
                          ),
                        ],
                      ),
                    ],
                  ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
