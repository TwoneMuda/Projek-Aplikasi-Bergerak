import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:laporin/app/routes.dart';
import 'package:laporin/core/utils/formatters.dart';
import 'package:laporin/core/widgets/empty_state.dart';
import 'package:laporin/features/items/data/providers.dart';
import 'package:laporin/features/items/domain/item.dart';
import 'package:laporin/features/items/presentation/item_style.dart';
import 'package:laporin/features/items/presentation/widgets/item_visual.dart';
import 'package:laporin/features/items/presentation/widgets/type_badge.dart';

class ItemDetailPage extends ConsumerWidget {
  const ItemDetailPage({super.key, required this.itemId});

  final int itemId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final item = ref.watch(itemProvider(itemId));

    return item.when(
      loading: () => const _LoadingDetail(),
      error: (error, stackTrace) => _MessageDetail(
        icon: Icons.error_outline_rounded,
        title: 'Gagal memuat detail',
        message: 'Terjadi kesalahan saat mengambil data barang.',
        actionLabel: 'Coba lagi',
        onAction: () => ref.invalidate(itemProvider(itemId)),
      ),
      data: (value) {
        if (value == null) {
          return const _MessageDetail(
            icon: Icons.search_off_rounded,
            title: 'Barang tidak ditemukan',
            message: 'Laporan ini mungkin sudah dihapus atau tautannya tidak valid.',
          );
        }
        return _DetailBody(item: value);
      },
    );
  }
}

class _DetailBody extends StatelessWidget {
  const _DetailBody({required this.item});

  final Item item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 280,
            backgroundColor: scheme.surface,
            surfaceTintColor: Colors.transparent,
            leadingWidth: 64,
            leading: Padding(
              padding: const EdgeInsets.only(left: 16, top: 6, bottom: 6),
              child: _CircleIconButton(
                icon: Icons.arrow_back_rounded,
                onPressed: () => _goBack(context),
              ),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: ItemVisual(
                item: item,
                borderRadius: BorderRadius.zero,
                iconSize: 84,
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      TypeBadge(type: item.type),
                      const SizedBox(width: 8),
                      _StatusBadge(status: item.status),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    item.title,
                    style: theme.textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 20),
                  _InfoTile(
                    icon: Icons.place_outlined,
                    label: 'Lokasi',
                    value: item.location,
                  ),
                  const SizedBox(height: 12),
                  _InfoTile(
                    icon: Icons.event_outlined,
                    label: 'Tanggal',
                    value: formatDate(item.date),
                  ),
                  const SizedBox(height: 12),
                  _InfoTile(
                    icon: Icons.person_outline_rounded,
                    label: 'Dilaporkan oleh',
                    value: item.reporterName,
                  ),
                  const SizedBox(height: 12),
                  _InfoTile(
                    icon: item.category.kind.icon,
                    label: 'Kategori',
                    value: item.category.name,
                  ),
                  const SizedBox(height: 24),
                  Divider(color: scheme.outlineVariant),
                  const SizedBox(height: 20),
                  Text('Deskripsi', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Text(
                    item.description,
                    style: theme.textTheme.bodyMedium?.copyWith(height: 1.6),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final ItemStatus status;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: status.color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            status.label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: scheme.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 20, color: scheme.primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  const _CircleIconButton({required this.icon, required this.onPressed});

  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 1,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: Icon(icon, size: 20, color: Colors.black87),
      ),
    );
  }
}

class _LoadingDetail extends StatelessWidget {
  const _LoadingDetail();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => _goBack(context),
        ),
      ),
      body: const Center(child: CircularProgressIndicator()),
    );
  }
}

class _MessageDetail extends StatelessWidget {
  const _MessageDetail({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => _goBack(context),
        ),
      ),
      body: Center(
        child: EmptyState(
          icon: icon,
          title: title,
          message: message,
          actionLabel: actionLabel,
          onAction: onAction,
        ),
      ),
    );
  }
}

void _goBack(BuildContext context) {
  if (context.canPop()) {
    context.pop();
  } else {
    context.go(Routes.home);
  }
}
