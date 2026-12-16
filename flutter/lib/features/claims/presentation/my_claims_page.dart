import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:laporin/app/routes.dart';
import 'package:laporin/core/errors/app_exception.dart';
import 'package:laporin/core/utils/formatters.dart';
import 'package:laporin/core/widgets/empty_state.dart';
import 'package:laporin/features/claims/data/claim_providers.dart';
import 'package:laporin/features/claims/domain/claim.dart';
import 'package:laporin/features/claims/presentation/widgets/claim_status_badge.dart';
import 'package:laporin/features/items/data/providers.dart';
import 'package:laporin/features/items/domain/item.dart';
import 'package:laporin/features/items/presentation/widgets/item_visual.dart';

class MyClaimsPage extends ConsumerWidget {
  const MyClaimsPage({super.key});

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
    final claims = ref.watch(myClaimsProvider);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => _goBack(context),
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: 'Kembali',
        ),
        title: const Text('Klaim saya'),
      ),
      body: SafeArea(
        top: false,
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(myClaimsProvider);
            try {
              await ref.read(myClaimsProvider.future);
            } catch (_) {}
          },
          child: _buildContent(context, ref, claims, theme, scheme),
        ),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<List<Claim>> claims,
    ThemeData theme,
    ColorScheme scheme,
  ) {
    final list = claims.value;

    if (list == null && claims.hasError) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 96),
          EmptyState(
            icon: Icons.error_outline_rounded,
            title: 'Gagal memuat klaim',
            message: errorMessageFrom(
              claims.error,
              fallback: 'Terjadi kesalahan saat mengambil klaimmu. Coba lagi.',
            ),
            actionLabel: 'Coba lagi',
            onAction: () => ref.invalidate(myClaimsProvider),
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
            icon: Icons.fact_check_outlined,
            title: 'Belum ada klaim',
            message: 'Klaim yang kamu ajukan untuk barang temuan akan muncul di sini.',
            actionLabel: 'Lihat barang temuan',
            onAction: () {
              ref.read(itemQueryProvider.notifier).setType(ItemType.found);
              context.go(Routes.home);
            },
          ),
        ],
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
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
                    '${list.length} klaim',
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

        final claim = list[index - 1];
        final item = claim.item;
        return _MyClaimCard(
          claim: claim,
          item: item,
          onTap: item == null ? null : () => context.push(Routes.item(item.id)),
        );
      },
    );
  }
}

class _MyClaimCard extends StatelessWidget {
  const _MyClaimCard({
    required this.claim,
    required this.item,
    required this.onTap,
  });

  final Claim claim;
  final Item? item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final currentItem = item;

    return Material(
      color: theme.cardTheme.color,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (currentItem != null)
                    ItemVisual(
                      item: currentItem,
                      size: 64,
                      borderRadius: BorderRadius.circular(14),
                    )
                  else
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        Icons.inventory_2_outlined,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          currentItem?.title ?? 'Barang tidak ditemukan',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            ClaimStatusBadge(status: claim.status),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                formatDate(claim.createdAt),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (onTap != null) ...[
                    const SizedBox(width: 4),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: scheme.onSurfaceVariant,
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 10),
              Text(
                claim.message,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
