import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/providers/auth_providers.dart';
import '../../features/auth/models/user.dart';
import '../../features/auth/view/login_page.dart';
import '../../features/listings/view/listings_page.dart';
import '../../features/property_detail/view/property_detail_page.dart';
import '../../features/favorites/view/favorites_page.dart';
import '../../features/profile/view/profile_page.dart';
// Role-specific placeholder pages:
import '../../features/agent/view/my_listings_page.dart';
import '../../features/agent/view/leads_page.dart';
import '../../features/owner/view/my_properties_page.dart';
import '../../features/inquiries/view/my_inquiries_page.dart';
import '../../features/auth/view/signup_page.dart';
import '../../features/settings/settings_page.dart';
import '../../features/listings/models/property.dart';

final _routerProvider = Provider<GoRouter>((ref) {
  final auth = ref.watch(authStateProvider);

  String roleHome(UserRole role) {
    switch (role) {
      case UserRole.agent:
        return '/my-listings';
      case UserRole.owner:
        return '/my-properties';
      case UserRole.admin:
      case UserRole.buyer:
      case UserRole.guest:
        return '/listings';
    }
  }

  bool isProtected(String loc) {
    // Only these require auth; guests can view everything else (including / and /listings)
    const protectedRoots = <String>{
      '/favorites',
      '/inquiries',
      '/profile',
      '/my-listings',
      '/leads',
      '/my-properties',
      '/settings', // optional – keep if your settings needs auth
    };
    return protectedRoots.any((p) => loc.startsWith(p));
  }

  return GoRouter(
    // Start at "/" (we'll redirect "/" -> "/listings" below)
    initialLocation: '/',
    redirect: (ctx, state) {
      // Avoid redirect loops while bootstrapping auth
      if (!auth.initialized) return null;

      final loggedIn = auth.isAuthenticated;
      final loc = state.matchedLocation;

      final loggingIn = loc == '/login' || loc == '/signup';

      // Guests: allow everything except protected routes
      if (!loggedIn) {
        if (isProtected(loc)) {
          final from = Uri.encodeComponent(state.uri.toString());
          return '/login?from=$from';
        }
        // Let guests proceed (e.g., /, /listings, /property/123)
        return null;
      }

      // Logged-in users visiting /login or /signup → send them away
      if (loggingIn) {
        final from = state.uri.queryParameters['from'];
        return from != null ? Uri.decodeComponent(from) : roleHome(auth.role);
      }

      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (_, __) => const LoginPage()),
      GoRoute(path: '/signup', builder: (_, __) => const SignupPage()),

      // Make "/" the home and send it to the listings page for a consistent URL
      GoRoute(path: '/', redirect: (_, __) => '/listings'),

      ShellRoute(
        builder: (context, state, child) => AppNavScaffold(child: child),
        routes: [
          GoRoute(path: '/listings', builder: (_, __) => const ListingsPage()),
          GoRoute(
              path: '/favorites', builder: (_, __) => const FavoritesPage()),
          GoRoute(
              path: '/inquiries', builder: (_, __) => const MyInquiriesPage()),
          GoRoute(path: '/profile', builder: (_, __) => const ProfilePage()),
          GoRoute(path: '/settings', builder: (_, __) => const SettingsPage()),

          // Role-specific roots
          GoRoute(
              path: '/my-listings', builder: (_, __) => const MyListingsPage()),
          GoRoute(path: '/leads', builder: (_, __) => const LeadsPage()),
          GoRoute(
              path: '/my-properties',
              builder: (_, __) => const MyPropertiesPage()),
        ],
      ),
      GoRoute(
          path: '/property/:id',
          builder: (ctx, state) {
            final property = state.extra as Property;
            return PropertyDetailPage(property: property);
          }),
    ],
  );
});

class AppNavScaffold extends ConsumerWidget {
  final Widget child;
  const AppNavScaffold({super.key, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(authStateProvider).role;
    final location = GoRouterState.of(context).uri.toString();

    // Build destinations by role
    final destinations = _destinationsFor(role);
    final index = _selectedIndexFor(location, role);

    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) {
          if (i == index) return;
          final paths = _pathsFor(role);
          context.go(paths[i]);
        },
        destinations: destinations,
      ),
    );
  }

  List<NavigationDestination> _destinationsFor(UserRole role) {
    switch (role) {
      case UserRole.agent:
        return const [
          NavigationDestination(
              icon: Icon(Icons.home_outlined), label: 'Listings'),
          NavigationDestination(icon: Icon(Icons.domain), label: 'My Listings'),
          NavigationDestination(
              icon: Icon(Icons.inbox_outlined), label: 'Leads'),
          NavigationDestination(
              icon: Icon(Icons.person_outline), label: 'Profile'),
        ];
      case UserRole.owner:
        return const [
          NavigationDestination(
              icon: Icon(Icons.home_outlined), label: 'Listings'),
          NavigationDestination(
              icon: Icon(Icons.apartment), label: 'My Properties'),
          NavigationDestination(
              icon: Icon(Icons.person_outline), label: 'Profile'),
        ];
      case UserRole.admin:
      case UserRole.buyer:
      case UserRole.guest:
        return const [
          NavigationDestination(
              icon: Icon(Icons.home_outlined), label: 'Listings'),
          NavigationDestination(
              icon: Icon(Icons.favorite_border), label: 'Favorites'),
          NavigationDestination(
              icon: Icon(Icons.inbox_outlined),
              label: 'Inquiries'), // 👈 Add this
          NavigationDestination(
              icon: Icon(Icons.person_outline), label: 'Profile'),
        ];
    }
  }

  List<String> _pathsFor(UserRole role) {
    switch (role) {
      case UserRole.agent:
        return ['/listings', '/my-listings', '/leads', '/profile'];
      case UserRole.owner:
        return ['/listings', '/my-properties', '/profile'];
      case UserRole.admin:
      case UserRole.buyer:
      case UserRole.guest:
        return ['/listings', '/favorites', '/inquiries', '/profile'];
    }
  }

  int _selectedIndexFor(String location, UserRole role) {
    // Parse safely (handles query/fragment)
    final uri = Uri.tryParse(location);
    String path = (uri?.path ?? location).trim();
    if (path.isEmpty) path = '/';

    // Normalize "/" to "/listings"
    if (path == '/') path = '/listings';

    // Treat detail pages as belonging to the Listings tab
    bool isListingsFamily(String p) =>
        p == '/listings' ||
        p.startsWith('/listings/') ||
        p.startsWith('/property/'); // any /property/:id

    final paths = _pathsFor(role);

    if (isListingsFamily(path)) {
      final idx = paths.indexOf('/listings');
      return idx >= 0 ? idx : 0;
    }

    // Match exact or as a prefix (e.g., /profile/edit -> /profile)
    for (var i = 0; i < paths.length; i++) {
      final base = paths[i];
      if (path == base || path.startsWith('$base/')) return i;
    }

    return 0;
  }
}

class RealStateApp extends ConsumerWidget {
  const RealStateApp({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(_routerProvider);
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      theme: ThemeData(useMaterial3: true),
    );
  }
}
