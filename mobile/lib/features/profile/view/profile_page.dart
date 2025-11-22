// lib/features/profile/view/profile_page.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../auth/providers/auth_providers.dart';

class ProfilePage extends ConsumerStatefulWidget {
  const ProfilePage({super.key});

  @override
  ConsumerState<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends ConsumerState<ProfilePage> {
  bool _busy = false; // guard against double actions

  Future<void> _logout(BuildContext context) async {
    if (_busy) return;
    setState(() => _busy = true);

    final ok = await showDialog<bool>(
      context: context,
      useRootNavigator: true, // ensure dialog uses root navigator
      builder: (_) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text('You will need to sign in again.'),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.of(context, rootNavigator: true).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(context, rootNavigator: true).pop(true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );

    if (ok == true) {
      // Defer to the NEXT FRAME so all pop/gesture routes are fully closed
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        await ref.read(authStateProvider.notifier).signOut();
        // No manual navigation; GoRouter redirect will push to /login
      });
    }

    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        children: [
          const SizedBox(height: 16),
          const CircleAvatar(radius: 36, child: Icon(Icons.person, size: 36)),
          const SizedBox(height: 12),
          const Center(
              child: Text('Signed in', style: TextStyle(fontSize: 16))),
          const SizedBox(height: 24),
          const Divider(),

          // Settings
          ListTile(
            leading: const Icon(Icons.settings),
            title: const Text('Settings'),
            subtitle: const Text('App preferences'),
            onTap: _busy ? null : () => context.push('/settings'),
          ),

          const Divider(),

          // Logout
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text('Logout', style: TextStyle(color: Colors.red)),
            onTap: _busy ? null : () => _logout(context),
          ),
        ],
      ),
    );
  }
}
