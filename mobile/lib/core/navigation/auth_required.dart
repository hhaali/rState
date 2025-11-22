import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Wrap an action that may 401. On 401, push /login?from=&lt;returnTo&gt; and show a snackbar.
/// Returns the action's result (or null if redirected).
Future<T?> authRequired<T>(
  BuildContext context,
  Future<T> Function() action, {
  required String returnTo,
  String snackbar = 'Please sign in to continue',
}) async {
  try {
    return await action();
  } on DioException catch (e) {
    if (e.response?.statusCode == 401) {
      final from = Uri.encodeComponent(returnTo);
      if (context.mounted) {
        context.push('/login?from=$from');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(snackbar)),
        );
      }
      return null;
    }
    rethrow;
  }
}
