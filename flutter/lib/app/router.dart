import 'package:go_router/go_router.dart';
import 'package:laporin/app/routes.dart';
import 'package:laporin/features/items/presentation/home_page.dart';
import 'package:laporin/features/items/presentation/item_detail_page.dart';

final router = GoRouter(
  initialLocation: Routes.home,
  routes: [
    GoRoute(
      path: Routes.home,
      builder: (context, state) => const HomePage(),
    ),
    GoRoute(
      path: Routes.itemDetail,
      builder: (context, state) {
        final id = int.tryParse(state.pathParameters['id'] ?? '');
        return ItemDetailPage(itemId: id ?? -1);
      },
    ),
  ],
);
