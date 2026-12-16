import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:laporin/app/routes.dart';
import 'package:laporin/core/errors/app_exception.dart';
import 'package:laporin/core/utils/formatters.dart';
import 'package:laporin/core/widgets/empty_state.dart';
import 'package:laporin/features/auth/data/auth_providers.dart';
import 'package:laporin/features/claims/data/claim_providers.dart';
import 'package:laporin/features/claims/domain/claim.dart';
import 'package:laporin/features/claims/domain/claim_exception.dart';
import 'package:laporin/features/claims/presentation/widgets/claim_item_summary.dart';
import 'package:laporin/features/claims/presentation/widgets/claim_status_badge.dart';
import 'package:laporin/features/items/data/providers.dart';
import 'package:laporin/features/items/domain/item.dart';
import 'package:laporin/features/items/presentation/item_style.dart';

class ItemClaimsPage extends ConsumerStatefulWidget {
  const ItemClaimsPage({super.key, required this.itemId});

  final int itemId;

  @override
  ConsumerState<ItemClaimsPage> createState() => _ItemClaimsPageState();
}

class _ItemClaimsPageState extends ConsumerState<ItemClaimsPage> {
  ({int claimId, bool approve})? _processing;

  void _goBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.home);
    }
  }

  Future<void> _refresh() async {
    ref.invalidate(itemProvider(widget.itemId));
    ref.invalidate(itemClaimsProvider(widget.itemId));
    try {
      await ref.read(itemClaimsProvider(widget.itemId).future);
    } catch (_) {}
  }

  Future<void> _resolve(Claim claim, {required bool approve}) async {
    if (_processing != null) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final scheme = Theme.of(dialogContext).colorScheme;
        return AlertDialog(
          title: Text(approve ? 'Setujui klaim ini?' : 'Tolak klaim ini?'),
          content: Text(
            approve
                ? 'Klaim dari ${claim.userName} akan disetujui dan status barang menjadi Diklaim. Klaim lain yang masih menunggu akan otomatis ditolak.'
                : 'Klaim dari ${claim.userName} akan ditolak. Barang tetap bisa diklaim pengguna lain.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: approve
                  ? null
                  : FilledButton.styleFrom(
                      backgroundColor: scheme.error,
                      foregroundColor: scheme.onError,
                    ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(approve ? 'Setujui' : 'Tolak'),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) {
      return;
    }

    setState(() => _processing = (claimId: claim.id, approve: approve));

    try {
      await ref
          .read(claimRepositoryProvider)
          .updateClaimStatus(
            claim.id,
            approve ? ClaimStatus.approved : ClaimStatus.rejected,
          );
      ref.invalidate(itemClaimsProvider(widget.itemId));
      ref.invalidate(myClaimsProvider);
      ref.invalidate(itemProvider(widget.itemId));
      ref.invalidate(itemsProvider);
      ref.invalidate(myItemsProvider);
      if (!mounted) {
        return;
      }
      setState(() => _processing = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            approve
                ? 'Klaim ${claim.userName} disetujui'
                : 'Klaim ${claim.userName} ditolak',
          ),
        ),
      );
    } on ClaimException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _processing = null);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() => _processing = null);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal memproses klaim. Coba lagi.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final itemAsync = ref.watch(itemProvider(widget.itemId));
    final claims = ref.watch(itemClaimsProvider(widget.itemId));
    final user = ref.watch(currentUserProvider);
    final item = itemAsync.value;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: _goBack,
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: 'Kembali',
        ),
        title: const Text('Klaim barang'),
      ),
      body: SafeArea(
        top: false,
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: _buildContent(itemAsync, claims, item, user?.id),
        ),
      ),
    );
  }

  Widget _buildContent(
    AsyncValue<Item?> itemAsync,
    AsyncValue<List<Claim>> claims,
    Item? item,
    int? userId,
  ) {
    if (item == null && itemAsync.isLoading && !itemAsync.hasError) {
      return const Center(child: CircularProgressIndicator());
    }

    if (item == null && itemAsync.hasError) {
      return _messageList(
        EmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Gagal memuat barang',
          message: errorMessageFrom(
            itemAsync.error,
            fallback: 'Terjadi kesalahan saat mengambil data barang.',
          ),
          actionLabel: 'Coba lagi',
          onAction: () => ref.invalidate(itemProvider(widget.itemId)),
        ),
      );
    }

    if (item == null) {
      return _messageList(
        const EmptyState(
          icon: Icons.search_off_rounded,
          title: 'Barang tidak ditemukan',
          message:
              'Laporan ini mungkin sudah dihapus atau tautannya tidak valid.',
        ),
      );
    }

    if (item.reporterId != userId) {
      return _messageList(
        const EmptyState(
          icon: Icons.lock_outline_rounded,
          title: 'Kamu tidak berhak melihat klaim ini',
          message: 'Hanya pelapor barang yang bisa mengelola klaim.',
        ),
      );
    }

    final list = claims.value;
    if (list == null && claims.hasError) {
      return _messageList(
        EmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Gagal memuat klaim',
          message: errorMessageFrom(
            claims.error,
            fallback: 'Terjadi kesalahan saat mengambil klaim barang ini.',
          ),
          actionLabel: 'Coba lagi',
          onAction: () => ref.invalidate(itemClaimsProvider(widget.itemId)),
        ),
      );
    }

    if (list == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (list.isEmpty) {
      return _messageList(
        Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: ClaimItemSummary(item: item),
            ),
            const EmptyState(
              icon: Icons.inbox_outlined,
              title: 'Belum ada klaim',
              message: 'Klaim dari pengguna lain untuk barang ini akan muncul di sini.',
            ),
          ],
        ),
      );
    }

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final pendingCount = list
        .where((claim) => claim.status == ClaimStatus.pending)
        .length;

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
      itemCount: list.length + 1,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        if (index == 0) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClaimItemSummary(item: item),
              if (claims.isLoading) ...[
                const SizedBox(height: 12),
                const LinearProgressIndicator(minHeight: 2),
              ],
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Klaim masuk',
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  Text(
                    '${list.length} klaim',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                item.status != ItemStatus.open
                    ? 'Barang sudah berstatus ${item.status.label}. Klaim yang tersisa tidak dapat diproses.'
                    : pendingCount > 0
                    ? 'Setujui satu klaim yang paling meyakinkan. Klaim lain yang masih menunggu akan otomatis ditolak.'
                    : 'Semua klaim sudah diproses.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.45,
                ),
              ),
            ],
          );
        }

        final claim = list[index - 1];
        return _ClaimCard(
          claim: claim,
          processing: _processing,
          onApprove: () => _resolve(claim, approve: true),
          onReject: () => _resolve(claim, approve: false),
        );
      },
    );
  }

  Widget _messageList(Widget child) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(top: 48),
      children: [child],
    );
  }
}

class _ClaimCard extends StatelessWidget {
  const _ClaimCard({
    required this.claim,
    required this.processing,
    required this.onApprove,
    required this.onReject,
  });

  final Claim claim;
  final ({int claimId, bool approve})? processing;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final busy = processing != null;
    final approving = processing?.claimId == claim.id && processing!.approve;
    final rejecting = processing?.claimId == claim.id && !processing!.approve;
    final evidence = claim.evidenceBytes;
    final evidenceUrl = claim.evidenceUrl;
    final hasEvidence = evidence != null || evidenceUrl != null;
    final initial = claim.userName.trim().isEmpty
        ? '?'
        : claim.userName.trim().substring(0, 1).toUpperCase();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: scheme.primary.withValues(alpha: 0.12),
                child: Text(
                  initial,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: scheme.primary,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      claim.userName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      formatDate(claim.createdAt),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ClaimStatusBadge(status: claim.status),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            claim.message,
            style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
          ),
          if (hasEvidence) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: evidence != null
                  ? Image.memory(
                      evidence,
                      width: double.infinity,
                      height: 170,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                          _brokenEvidence(scheme),
                    )
                  : Image.network(
                      evidenceUrl!,
                      width: double.infinity,
                      height: 170,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                          _brokenEvidence(scheme),
                    ),
            ),
          ],
          if (claim.status == ClaimStatus.pending) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: busy ? null : onReject,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: scheme.error,
                      side: BorderSide(
                        color: scheme.error.withValues(alpha: 0.4),
                      ),
                    ),
                    child: rejecting
                        ? SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: scheme.error,
                            ),
                          )
                        : const Text('Tolak'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: busy ? null : onApprove,
                    child: approving
                        ? SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: scheme.onPrimary,
                            ),
                          )
                        : const Text('Setujui'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _brokenEvidence(ColorScheme scheme) {
    return Container(
      width: double.infinity,
      height: 80,
      color: scheme.surfaceContainerHighest,
      child: Icon(Icons.broken_image_outlined, color: scheme.onSurfaceVariant),
    );
  }
}
