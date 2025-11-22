import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../auth/providers/auth_providers.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          const SizedBox(height: 12),
          // Example: Account Section
          ListTile(
            leading: const Icon(Icons.person),
            title: const Text('Account'),
            subtitle: const Text('Manage your profile & login'),
            onTap: () {
              // could navigate to profile details if implemented
            },
          ),
          const Divider(),

          // Theme toggle (placeholder)
          SwitchListTile(
            secondary: const Icon(Icons.brightness_6),
            title: const Text('Dark Mode'),
            value: Theme.of(context).brightness == Brightness.dark,
            onChanged: (_) {
              // Implement theme switching with a provider later
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                    content: Text('Theme switching not yet implemented')),
              );
            },
          ),
          const Divider(),

          // Logout option
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text('Logout', style: TextStyle(color: Colors.red)),
            onTap: () async {
              // Defer execution to avoid navigator lock
              Future.microtask(() async {
                await ref.read(authStateProvider.notifier).signOut();
                // GoRouter redirect will push you back to /login automatically
              });
            },
          ),
        ],
      ),
    );
  }
}
