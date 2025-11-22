import 'package:flutter/material.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/network/endpoints.dart';

class MyInquiriesPage extends StatefulWidget {
  const MyInquiriesPage({super.key});

  @override
  State<MyInquiriesPage> createState() => _MyInquiriesPageState();
}

class _MyInquiriesPageState extends State<MyInquiriesPage> {
  late Future<List<_InquiryItem>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<_InquiryItem>> _load() async {
    final dio = DioClient.instance.dio;
    final res = await dio.get(
      Api.inquiries,
      queryParameters: {'mine': '1'},
    );

    final List data =
        res.data is List ? (res.data as List) : (res.data['results'] ?? []);

    return data.map<_InquiryItem>((raw) {
      final Map<String, dynamic> j = Map<String, dynamic>.from(raw as Map);

      // property can be an int or a map
      int? propertyId;
      String? propertyTitle;
      final p = j['property'];
      if (p is num) {
        propertyId = p.toInt();
      } else if (p is Map) {
        propertyId = (p['id'] as num?)?.toInt();
        propertyTitle = (p['title'] as String?) ?? propertyTitle;
      }

      return _InquiryItem(
        id: (j['id'] as num).toInt(),
        propertyId: propertyId,
        propertyTitle: propertyTitle,
        name: j['name']?.toString(),
        email: j['email']?.toString(),
        phone: j['phone']?.toString(),
        message: j['message']?.toString(),
        createdAt: _parseDate(j['created_at']),
      );
    }).toList();
  }

  Future<void> _refresh() async {
    final f = _load();
    setState(() => _future = f);
    await f;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Inquiries')),
      body: FutureBuilder<List<_InquiryItem>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return _ErrorView(
              error: snap.error,
              onRetry: _refresh,
            );
          }
          final items = snap.data ?? const [];

          if (items.isEmpty) {
            return const _EmptyView();
          }

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              itemCount: items.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final it = items[i];
                final subtitleParts = <String>[
                  if ((it.message ?? '').isNotEmpty) it.message!,
                  if ((it.email ?? '').isNotEmpty) 'Email: ${it.email}',
                  if ((it.phone ?? '').isNotEmpty) 'Phone: ${it.phone}',
                ];

                return ListTile(
                  leading: const Icon(Icons.question_answer_outlined),
                  title: Text(
                    it.propertyTitle ??
                        (it.propertyId != null
                            ? 'Property #${it.propertyId}'
                            : 'Property'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    subtitleParts.join(' • '),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Text(
                    _formatDate(it.createdAt),
                    style: Theme.of(context).textTheme.bodySmall,
                    textAlign: TextAlign.right,
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

// ---------- helpers & small view models ----------

class _InquiryItem {
  final int id;
  final int? propertyId;
  final String? propertyTitle;
  final String? name;
  final String? email;
  final String? phone;
  final String? message;
  final DateTime? createdAt;

  _InquiryItem({
    required this.id,
    required this.propertyId,
    this.propertyTitle,
    this.name,
    this.email,
    this.phone,
    this.message,
    this.createdAt,
  });
}

DateTime? _parseDate(dynamic v) {
  if (v == null) return null;
  if (v is String) return DateTime.tryParse(v);
  if (v is num) {
    final n = v.toInt();
    if (n > 1e12) return DateTime.fromMillisecondsSinceEpoch(n);
    if (n > 1e9) return DateTime.fromMillisecondsSinceEpoch(n * 1000);
  }
  return null;
}

String _formatDate(DateTime? d) {
  if (d == null) return '';
  // Simple yyyy-mm-dd hh:mm; adjust to your needs or use intl package
  String two(int n) => n.toString().padLeft(2, '0');
  return '${d.year}-${two(d.month)}-${two(d.day)} ${two(d.hour)}:${two(d.minute)}';
}

class _EmptyView extends StatelessWidget {
  const _EmptyView();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.mark_chat_unread_outlined, size: 48),
            const SizedBox(height: 12),
            Text(
              'You have no inquiries yet',
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Ask about a property from the detail page to see it here.',
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.error, required this.onRetry});
  final Object? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48),
            const SizedBox(height: 12),
            Text(
              'Failed to load inquiries',
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              '$error',
              style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
