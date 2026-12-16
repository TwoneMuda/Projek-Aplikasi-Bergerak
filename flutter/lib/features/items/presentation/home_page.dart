import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:laporin/app/routes.dart';
import 'package:laporin/core/errors/app_exception.dart';
import 'package:laporin/core/widgets/brand_mark.dart';
import 'package:laporin/core/widgets/empty_state.dart';
import 'package:laporin/features/auth/data/auth_providers.dart';
import 'package:laporin/features/auth/domain/auth_user.dart';
import 'package:laporin/features/items/data/providers.dart';
import 'package:laporin/features/items/domain/category.dart';
import 'package:laporin/features/items/domain/item.dart';
import 'package:laporin/features/items/presentation/item_style.dart';
import 'package:laporin/features/items/presentation/widgets/item_card.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _search(String value) {
    ref.read(itemQueryProvider.notifier).setSearch(value);
    setState(() {});
  }

  void _clearSearch() {
    _searchController.clear();
    _search('');
  }

  void _resetFilters() {
    _searchController.clear();
    ref.read(itemQueryProvider.notifier).reset();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final query = ref.watch(itemQueryProvider);
    final items = ref.watch(itemsProvider);
    final categories = ref.watch(categoriesProvider);
    final list = items.value;

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(Routes.newReport),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Lapor'),
      ),
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(itemsProvider);
            await ref.read(itemsProvider.future);
          },
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              const SliverPadding(
                padding: EdgeInsets.fromLTRB(20, 12, 20, 0),
                sliver: SliverToBoxAdapter(child: _Header()),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                sliver: SliverToBoxAdapter(
                  child: TextField(
                    controller: _searchController,
                    onChanged: _search,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: 'Cari barang, lokasi, atau kategori',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _searchController.text.isEmpty
                          ? null
                          : IconButton(
                              onPressed: _clearSearch,
                              icon: const Icon(Icons.close_rounded),
                              tooltip: 'Hapus pencarian',
                            ),
                    ),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                sliver: SliverToBoxAdapter(
                  child: SegmentedButton<ItemType?>(
                    expandedInsets: EdgeInsets.zero,
                    showSelectedIcon: false,
                    segments: [
                      const ButtonSegment<ItemType?>(
                        value: null,
                        label: Text('Semua'),
                      ),
                      for (final type in ItemType.values)
                        ButtonSegment<ItemType?>(
                          value: type,
                          label: Text(type.label),
                        ),
                    ],
                    selected: {query.type},
                    onSelectionChanged: (selection) {
                      ref
                          .read(itemQueryProvider.notifier)
                          .setType(selection.first);
                    },
                    style: SegmentedButton.styleFrom(
                      selectedBackgroundColor: scheme.primary,
                      selectedForegroundColor: scheme.onPrimary,
                      foregroundColor: scheme.onSurfaceVariant,
                      side: BorderSide(color: scheme.outlineVariant),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      textStyle: theme.textTheme.labelLarge?.copyWith(
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: categories.when(
                  data: (list) => _CategoryChips(
                    categories: list,
                    selectedId: query.categoryId,
                    onChanged: (id) {
                      ref.read(itemQueryProvider.notifier).setCategory(id);
                    },
                  ),
                  loading: () => const SizedBox(height: 56),
                  error: (error, stackTrace) => Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 12, 0),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            errorMessageFrom(
                              error,
                              fallback: 'Gagal memuat kategori. Coba lagi.',
                            ),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.error,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () => ref.invalidate(categoriesProvider),
                          child: const Text('Coba lagi'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                sliver: SliverToBoxAdapter(
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Laporan terbaru',
                          style: theme.textTheme.titleLarge,
                        ),
                      ),
                      if (list != null)
                        Text(
                          '${list.length} laporan',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (list != null && items.isLoading)
                const SliverToBoxAdapter(
                  child: LinearProgressIndicator(minHeight: 2),
                ),
              if (list == null && items.hasError)
                SliverToBoxAdapter(
                  child: EmptyState(
                    icon: Icons.error_outline_rounded,
                    title: 'Gagal memuat laporan',
                    message: errorMessageFrom(
                      items.error,
                      fallback:
                          'Terjadi kesalahan saat mengambil data. Coba lagi.',
                    ),
                    actionLabel: 'Coba lagi',
                    onAction: () => ref.invalidate(itemsProvider),
                  ),
                )
              else if (list == null)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 64),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                )
              else if (list.isEmpty)
                SliverToBoxAdapter(
                  child: EmptyState(
                    icon: Icons.search_off_rounded,
                    title: query.hasFilter
                        ? 'Barang tidak ditemukan'
                        : 'Belum ada laporan',
                    message: query.hasFilter
                        ? 'Coba kata kunci lain atau hapus filter yang sedang aktif.'
                        : 'Laporan barang hilang dan temuan akan muncul di sini.',
                    actionLabel: query.hasFilter ? 'Reset filter' : null,
                    onAction: query.hasFilter ? _resetFilters : null,
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 96),
                  sliver: SliverList.separated(
                    itemCount: list.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final item = list[index];
                      return ItemCard(
                        item: item,
                        onTap: () => context.push(Routes.item(item.id)),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends ConsumerWidget {
  const _Header();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final user = ref.watch(currentUserProvider);

    return Row(
      children: [
        const BrandMark(),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Laporin',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              Text(
                'Barang hilang & temuan',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        if (user != null) ...[
          const _HeaderLinkButton(
            tooltip: 'Klaim saya',
            icon: Icons.fact_check_outlined,
            route: Routes.myClaims,
          ),
          const SizedBox(width: 6),
          const _HeaderLinkButton(
            tooltip: 'Laporan saya',
            icon: Icons.assignment_outlined,
            route: Routes.myReports,
          ),
          const SizedBox(width: 6),
          _AccountButton(user: user),
        ],
      ],
    );
  }
}

class _HeaderLinkButton extends StatelessWidget {
  const _HeaderLinkButton({
    required this.tooltip,
    required this.icon,
    required this.route,
  });

  final String tooltip;
  final IconData icon;
  final String route;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Tooltip(
      message: tooltip,
      child: Material(
        color: scheme.surfaceContainerHighest,
        shape: CircleBorder(side: BorderSide(color: scheme.outlineVariant)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.push(route),
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(icon, size: 19, color: scheme.onSurfaceVariant),
          ),
        ),
      ),
    );
  }
}

class _AccountButton extends StatelessWidget {
  const _AccountButton({required this.user});

  final AuthUser user;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Tooltip(
      message: 'Akun saya',
      child: Material(
        color: scheme.primary.withValues(alpha: 0.1),
        shape: CircleBorder(
          side: BorderSide(color: scheme.primary.withValues(alpha: 0.25)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.push(Routes.profile),
          child: SizedBox(
            width: 40,
            height: 40,
            child: Center(
              child: Text(
                user.initials,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: scheme.primary,
                  fontSize: 13.5,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryChips extends StatelessWidget {
  const _CategoryChips({
    required this.categories,
    required this.selectedId,
    required this.onChanged,
  });

  final List<Category> categories;
  final int? selectedId;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
        itemCount: categories.length + 1,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          if (index == 0) {
            return _CategoryChip(
              label: 'Semua kategori',
              selected: selectedId == null,
              onSelected: () => onChanged(null),
            );
          }

          final category = categories[index - 1];
          return _CategoryChip(
            label: category.name,
            selected: selectedId == category.id,
            onSelected: () =>
                onChanged(selectedId == category.id ? null : category.id),
          );
        },
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: (value) => onSelected(),
      showCheckmark: false,
      selectedColor: scheme.primary,
      backgroundColor: theme.cardTheme.color,
      side: BorderSide(
        color: selected ? Colors.transparent : scheme.outlineVariant,
      ),
      labelStyle: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: selected ? scheme.onPrimary : scheme.onSurfaceVariant,
      ),
    );
  }
}
