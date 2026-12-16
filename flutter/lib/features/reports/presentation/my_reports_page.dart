import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:laporin/app/routes.dart';
import 'package:laporin/core/errors/app_exception.dart';
import 'package:laporin/core/widgets/empty_state.dart';
import 'package:laporin/features/items/data/providers.dart';
import 'package:laporin/features/items/domain/item.dart';
import 'package:laporin/features/items/presentation/widgets/item_card.dart';

class MyReportsPage extends ConsumerWidget {
  const MyReportsPage({super.key});

  void _goBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.home);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final reports = ref.watch(myItemsProvider);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => _goBack(context),
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: 'Kembali',
        ),
        title: const Text('Laporan saya'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(Routes.newReport),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Lapor'),
      ),
      body: SafeArea(
        top: false,
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(myItemsProvider);
            await ref.read(myItemsProvider.future);
          },
          child: _buildContent(context, ref, reports, theme, scheme),
        ),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<List<Item>> reports,
    ThemeData theme,
    ColorScheme scheme,
  ) {
    final list = reports.value;

    if (list == null && reports.hasError) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 96),
          EmptyState(
            icon: Icons.error_outline_rounded,
            title: 'Gagal memuat laporan',
            message: errorMessageFrom(
              reports.error,
              fallback:
                  'Terjadi kesalahan saat mengambil laporanmu. Coba lagi.',
            ),
            actionLabel: 'Coba lagi',
            onAction: () => ref.invalidate(myItemsProvider),
          ),
        ],
      );
    }

    if (list == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (list.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        children: [
          const SizedBox(height: 96),
          EmptyState(
            icon: Icons.assignment_outlined,
            title: 'Belum ada laporan',
            message: 'Laporan barang hilang atau temuan yang kamu buat akan muncul di sini.',
            actionLabel: 'Buat laporan',
            onAction: () => context.push(Routes.newReport),
          ),
        ],
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
      itemCount: list.length + 1,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 2),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${list.length} laporan',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
                Text(
                  'Terbaru di atas',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          );
        }

        final item = list[index - 1];
        return ItemCard(
          item: item,
          showStatus: true,
          onTap: () => context.push(Routes.item(item.id)),
        );
      },
    );
  }
}
