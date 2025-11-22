// lib/app/env.dart
class Env {
  // Match the key you’ll pass on the CLI
  static const baseUrl = String.fromEnvironment(
    'API_BASE',
    // keep the trailing slash when you pass it in
    defaultValue: 'http://10.0.2.2:8000/api/',
  );

  // (optional) other flags
  static const appEnv = String.fromEnvironment('APP_ENV', defaultValue: 'dev');
  static const appLang = String.fromEnvironment('APP_LANG', defaultValue: 'en');
}
