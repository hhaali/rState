import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/listings_repository.dart';
import '../models/property.dart';

final listingsRepoProvider = Provider((_) => ListingsRepository());

class ListingsFilter {
  final String? city;
  final String? neighborhood;
  final List<int> amenities;
  final String? search;
  final double? minPrice;
  final double? maxPrice;
  const ListingsFilter({
    this.city,
    this.neighborhood,
    this.amenities = const [],
    this.search,
    this.minPrice,
    this.maxPrice,
  });

  ListingsFilter copyWith({
    String? city,
    String? neighborhood,
    List<int>? amenities,
    String? search,
    double? minPrice,
    double? maxPrice,
  }) {
    return ListingsFilter(
      city: city ?? this.city,
      neighborhood: neighborhood ?? this.neighborhood,
      amenities: amenities ?? this.amenities,
      search: search ?? this.search,
      minPrice: minPrice ?? this.minPrice,
      maxPrice: maxPrice ?? this.maxPrice,
    );
  }
}

final listingsFilterProvider =
    StateProvider<ListingsFilter>((_) => const ListingsFilter());

class ListingsPager extends StateNotifier<AsyncValue<List<Property>>> {
  ListingsPager(this._ref) : super(const AsyncLoading());
  final Ref _ref;

  int _page = 1;
  int? _nextPage = 1;
  bool _isLoading = false; // 👈 guard
  final _items = <Property>[];

  Future<void> refresh() async {
    _page = 1;
    _nextPage = 1;
    _items.clear();
    await loadMore();
  }

  Future<void> loadMore() async {
    if (_isLoading || _nextPage == null) return; // 👈 prevent loops
    _isLoading = true;
    state = const AsyncLoading();

    try {
      final repo = _ref.read(listingsRepoProvider);
      final f = _ref.read(listingsFilterProvider);

      final result = await repo.fetchProperties(
        page: _page,
        city: f.city,
        neighborhood: f.neighborhood,
        amenityIds: f.amenities,
        search: f.search,
        minPrice: f.minPrice,
        maxPrice: f.maxPrice,
      );

      _items.addAll(result.items);
      _page = result.nextPage ?? _page;
      _nextPage = result.nextPage;

      state = AsyncData(_items.toList());
    } catch (e, st) {
      state = AsyncError(e, st); // 👈 surface error to UI
    } finally {
      _isLoading = false;
    }
  }
}

final listingsPagerProvider =
    StateNotifierProvider<ListingsPager, AsyncValue<List<Property>>>(
  (ref) => ListingsPager(ref),
);
