import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:laporin/app/routes.dart';
import 'package:laporin/core/errors/app_exception.dart';
import 'package:laporin/core/theme/app_colors.dart';
import 'package:laporin/core/utils/formatters.dart';
import 'package:laporin/core/widgets/empty_state.dart';
import 'package:laporin/features/auth/data/auth_providers.dart';
import 'package:laporin/features/claims/data/claim_providers.dart';
import 'package:laporin/features/claims/domain/claim.dart';
import 'package:laporin/features/claims/presentation/claim_style.dart';
import 'package:laporin/features/items/data/providers.dart';
import 'package:laporin/features/items/domain/item.dart';
import 'package:laporin/features/items/presentation/item_style.dart';
import 'package:laporin/features/items/presentation/widgets/item_visual.dart';
import 'package:laporin/features/items/presentation/widgets/status_badge.dart';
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
        message: errorMessageFrom(
          error,
          fallback: 'Terjadi kesalahan saat mengambil data barang.',
        ),
        actionLabel: 'Coba lagi',
        onAction: () => ref.invalidate(itemProvider(itemId)),
      ),
      data: (value) {
        if (value == null) {
          return const _MessageDetail(
            icon: Icons.search_off_rounded,
            title: 'Barang tidak ditemukan',
            message:
                'Laporan ini mungkin sudah dihapus atau tautannya tidak valid.',
          );
        }
        return _DetailBody(item: value);
      },
    );
  }
}

class _DetailBody extends ConsumerWidget {
  const _DetailBody({required this.item});

  final Item item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
                      StatusBadge(status: item.status),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(item.title, style: theme.textTheme.headlineSmall),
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
                  if (item.type == ItemType.found) ...[
                    const SizedBox(height: 24),
                    _ClaimSection(item: item),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ClaimSection extends ConsumerWidget {
  const _ClaimSection({required this.item});

  final Item item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    if (user == null) {
      return const SizedBox.shrink();
    }
    if (item.reporterId == user.id) {
      return _OwnerClaimPanel(item: item);
    }
    return _VisitorClaimPanel(item: item);
  }
}

class _OwnerClaimPanel extends ConsumerWidget {
  const _OwnerClaimPanel({required this.item});

  final Item item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final claims = ref.watch(itemClaimsProvider(item.id));
    final list = claims.value;
    final scheme = Theme.of(context).colorScheme;

    final String summary;
    if (claims.isLoading) {
      summary = 'Memuat klaim...';
    } else if (list != null) {
      summary = _summary(list);
    } else {
      summary = errorMessageFrom(
        claims.error,
        fallback: 'Terjadi kesalahan saat mengambil klaim barang ini.',
      );
    }

    final Widget? action;
    if (!claims.isLoading && list != null && list.isNotEmpty) {
      action = FilledButton.tonalIcon(
        onPressed: () => context.push(Routes.itemClaimsFor(item.id)),
        icon: const Icon(Icons.fact_check_outlined, size: 18),
        label: const Text('Kelola klaim'),
      );
    } else if (!claims.isLoading && list == null && claims.hasError) {
      action = OutlinedButton.icon(
        onPressed: () => ref.invalidate(itemClaimsProvider(item.id)),
        icon: const Icon(Icons.refresh_rounded, size: 18),
        label: const Text('Coba lagi'),
      );
    } else {
      action = null;
    }

    return _ClaimCard(
      icon: Icons.fact_check_outlined,
      tint: scheme.primary,
      title: 'Klaim masuk',
      message: summary,
      action: action,
    );
  }

  String _summary(List<Claim> claims) {
    if (claims.isEmpty) {
      return 'Belum ada yang mengklaim barang ini.';
    }
    final pending = claims
        .where((claim) => claim.status == ClaimStatus.pending)
        .length;
    if (pending > 0) {
      return '$pending klaim menunggu keputusanmu.';
    }
    if (item.status == ItemStatus.claimed) {
      return 'Barang sudah diklaim.';
    }
    return '${claims.length} klaim sudah diproses.';
  }
}

class _VisitorClaimPanel extends ConsumerWidget {
  const _VisitorClaimPanel({required this.item});

  final Item item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final claims = ref.watch(myClaimsProvider);
    final list = claims.value;

    if (claims.isLoading) {
      return const _ClaimCard(
        icon: Icons.hourglass_empty_rounded,
        tint: AppColors.seed,
        title: 'Memeriksa status klaim...',
        message: 'Sebentar, kami sedang memeriksa apakah kamu sudah pernah mengklaim barang ini.',
      );
    }

    if (list == null) {
      return _ClaimCard(
        icon: Icons.error_outline_rounded,
        tint: Theme.of(context).colorScheme.error,
        title: 'Gagal memeriksa status klaim',
        message: errorMessageFrom(
          claims.error,
          fallback: 'Terjadi kesalahan saat memuat klaimmu.',
        ),
        action: OutlinedButton.icon(
          onPressed: () => ref.invalidate(myClaimsProvider),
          icon: const Icon(Icons.refresh_rounded, size: 18),
          label: const Text('Coba lagi'),
        ),
      );
    }

    Claim? mine;
    for (final claim in list) {
      if (claim.itemId == item.id) {
        mine = claim;
        break;
      }
    }

    if (mine != null && mine.status == ClaimStatus.approved) {
      return _ClaimCard(
        icon: mine.status.icon,
        tint: mine.status.color,
        title: 'Klaim kamu disetujui',
        message:
            'Pelapor menyetujui klaimmu. Segera ambil barang di ${item.location}.',
        action: OutlinedButton.icon(
          onPressed: () => context.push(Routes.myClaims),
          icon: const Icon(Icons.fact_check_outlined, size: 18),
          label: const Text('Lihat klaim saya'),
        ),
      );
    }

    if (mine != null && mine.status == ClaimStatus.pending) {
      return _ClaimCard(
        icon: mine.status.icon,
        tint: mine.status.color,
        title: 'Klaim sedang ditinjau',
        message:
            'Pengajuan klaimmu sudah dikirim dan menunggu respons pelapor.',
        action: OutlinedButton.icon(
          onPressed: () => context.push(Routes.myClaims),
          icon: const Icon(Icons.fact_check_outlined, size: 18),
          label: const Text('Lihat klaim saya'),
        ),
      );
    }

    if (item.status != ItemStatus.open) {
      return const _ClaimCard(
        icon: Icons.lock_outline_rounded,
        tint: Color(0xFF64748B),
        title: 'Barang sudah tidak bisa diklaim',
        message: 'Barang ini sudah diklaim atau dikembalikan ke pemiliknya.',
      );
    }

    final rejected = mine?.status == ClaimStatus.rejected;
    return _ClaimCard(
      icon: rejected ? Icons.info_outline_rounded : Icons.fact_check_outlined,
      tint: rejected
          ? ClaimStatus.rejected.color
          : Theme.of(context).colorScheme.primary,
      title: rejected ? 'Klaim sebelumnya ditolak' : 'Barang ini milikmu?',
      message: rejected
          ? 'Pelapor menolak klaimmu. Kamu bisa mengajukan klaim lagi dengan bukti yang lebih jelas.'
          : 'Ajukan klaim dengan menjelaskan ciri-ciri barang agar pelapor yakin.',
      action: FilledButton.icon(
        onPressed: () => context.push(Routes.claim(item.id)),
        icon: const Icon(Icons.fact_check_outlined, size: 18),
        label: Text(rejected ? 'Ajukan klaim lagi' : 'Ajukan klaim'),
      ),
    );
  }
}

class _ClaimCard extends StatelessWidget {
  const _ClaimCard({
    required this.icon,
    required this.tint,
    required this.title,
    required this.message,
    this.action,
  });

  final IconData icon;
  final Color tint;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final actionWidget = action;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: tint.withValues(alpha: 0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: tint.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 20, color: tint),
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(title, style: theme.textTheme.titleMedium)),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            message,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
              height: 1.5,
            ),
          ),
          if (actionWidget != null) ...[
            const SizedBox(height: 14),
            SizedBox(width: double.infinity, child: actionWidget),
          ],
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
    return Tooltip(
      message: 'Kembali',
      child: Material(
        color: Colors.white,
        elevation: 1,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: Icon(icon, size: 20, color: Colors.black87),
        ),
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
          tooltip: 'Kembali',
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
          tooltip: 'Kembali',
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
