import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:laporin/app/routes.dart';
import 'package:laporin/features/auth/data/auth_providers.dart';
import 'package:laporin/features/auth/presentation/login_page.dart';
import 'package:laporin/features/auth/presentation/register_page.dart';
import 'package:laporin/features/auth/presentation/widgets/auth_boundary.dart';
import 'package:laporin/features/claims/presentation/claim_form_page.dart';
import 'package:laporin/features/claims/presentation/item_claims_page.dart';
import 'package:laporin/features/claims/presentation/my_claims_page.dart';
import 'package:laporin/features/items/presentation/home_page.dart';
import 'package:laporin/features/items/presentation/item_detail_page.dart';
import 'package:laporin/features/profile/presentation/change_password_page.dart';
import 'package:laporin/features/profile/presentation/edit_profile_page.dart';
import 'package:laporin/features/profile/presentation/profile_page.dart';
import 'package:laporin/features/reports/presentation/my_reports_page.dart';
import 'package:laporin/features/reports/presentation/report_form_page.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier(0);
  ref.onDispose(refresh.dispose);
  ref.listen(authControllerProvider, (previous, next) {
    final changed =
        previous?.isLoading != next.isLoading ||
        (previous?.value != null) != (next.value != null);
    if (changed) {
      refresh.value++;
    }
  });

  return GoRouter(
    initialLocation: Routes.home,
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authControllerProvider);
      if (auth.isLoading) {
        return null;
      }

      final location = state.matchedLocation;
      final onAuthPage =
          location == Routes.login || location == Routes.register;
      final signedIn = auth.value != null;

      if (!signedIn) {
        return onAuthPage ? null : Routes.login;
      }
      if (onAuthPage) {
        return Routes.home;
      }
      return null;
    },
    routes: [
      GoRoute(
        path: Routes.login,
        builder: (context, state) => const AuthBoundary(child: LoginPage()),
      ),
      GoRoute(
        path: Routes.register,
        builder: (context, state) => const AuthBoundary(child: RegisterPage()),
      ),
      GoRoute(
        path: Routes.home,
        builder: (context, state) =>
            const AuthBoundary(requireSignedIn: true, child: HomePage()),
      ),
      GoRoute(
        path: Routes.itemDetail,
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          return AuthBoundary(
            requireSignedIn: true,
            child: ItemDetailPage(itemId: id ?? -1),
          );
        },
      ),
      GoRoute(
        path: Routes.myReports,
        builder: (context, state) =>
            const AuthBoundary(requireSignedIn: true, child: MyReportsPage()),
      ),
      GoRoute(
        path: Routes.newReport,
        builder: (context, state) =>
            const AuthBoundary(requireSignedIn: true, child: ReportFormPage()),
      ),
      GoRoute(
        path: Routes.myClaims,
        builder: (context, state) =>
            const AuthBoundary(requireSignedIn: true, child: MyClaimsPage()),
      ),
      GoRoute(
        path: Routes.claimForm,
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          return AuthBoundary(
            requireSignedIn: true,
            child: ClaimFormPage(itemId: id ?? -1),
          );
        },
      ),
      GoRoute(
        path: Routes.itemClaims,
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          return AuthBoundary(
            requireSignedIn: true,
            child: ItemClaimsPage(itemId: id ?? -1),
          );
        },
      ),
      GoRoute(
        path: Routes.profile,
        builder: (context, state) =>
            const AuthBoundary(requireSignedIn: true, child: ProfilePage()),
      ),
      GoRoute(
        path: Routes.profileEdit,
        builder: (context, state) =>
            const AuthBoundary(requireSignedIn: true, child: EditProfilePage()),
      ),
      GoRoute(
        path: Routes.changePassword,
        builder: (context, state) => const AuthBoundary(
          requireSignedIn: true,
          child: ChangePasswordPage(),
        ),
      ),
    ],
  );
});
