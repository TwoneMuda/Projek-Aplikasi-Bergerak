import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:laporin/features/auth/data/auth_providers.dart';
import 'package:laporin/features/auth/presentation/splash_page.dart';

class AuthBoundary extends ConsumerWidget {
  const AuthBoundary({
    super.key,
    required this.child,
    this.requireSignedIn = false,
  });

  final Widget child;
  final bool requireSignedIn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    if (auth.isLoading) {
      return const SplashPage();
    }
    if ((auth.value != null) != requireSignedIn) {
      return const SplashPage();
    }
    return child;
  }
}
