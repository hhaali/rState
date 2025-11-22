import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/auth_repository.dart';
import '../models/user.dart';

class AuthState {
  final bool initialized;
  final bool isAuthenticated;
  final UserRole role;
  const AuthState({
    required this.initialized,
    required this.isAuthenticated,
    required this.role,
  });

  AuthState copyWith(
      {bool? initialized, bool? isAuthenticated, UserRole? role}) {
    return AuthState(
      initialized: initialized ?? this.initialized,
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      role: role ?? this.role,
    );
  }

  factory AuthState.initial() => const AuthState(
      initialized: false, isAuthenticated: false, role: UserRole.guest);
}

final authStateProvider =
    StateNotifierProvider<AuthController, AuthState>((ref) {
  return AuthController();
});

class AuthController extends StateNotifier<AuthState> {
  AuthController() : super(AuthState.initial()) {
    _init();
  }

  Future<void> _init() async {
    final hasT = await AuthRepository.instance.hasToken();
    if (!hasT) {
      state = state.copyWith(
          initialized: true, isAuthenticated: false, role: UserRole.guest);
      return;
    }
    try {
      final me = await AuthRepository.instance.fetchMe();
      state =
          AuthState(initialized: true, isAuthenticated: true, role: me.role);
    } catch (_) {
      // Token might be invalid; treat as logged out
      state = state.copyWith(
          initialized: true, isAuthenticated: false, role: UserRole.guest);
    }
  }

  /// Re-fetch user (after login) and mark authenticated.
  Future<void> reload() async {
    try {
      final me = await AuthRepository.instance.fetchMe();
      state = state.copyWith(
          initialized: true, isAuthenticated: true, role: me.role);
    } catch (_) {
      state = state.copyWith(
          initialized: true, isAuthenticated: false, role: UserRole.guest);
    }
  }

  Future<void> signOut() async {
    await AuthRepository.instance.logout();
    state = state.copyWith(isAuthenticated: false, role: UserRole.guest);
  }

  void setAuthenticated(bool value) {
    state = state.copyWith(
      initialized: true,
      isAuthenticated: value,
      // keep existing role
    );
  }
}
