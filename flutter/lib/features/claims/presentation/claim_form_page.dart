import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:laporin/app/routes.dart';
import 'package:laporin/core/errors/app_exception.dart';
import 'package:laporin/core/media/picked_image.dart';
import 'package:laporin/core/widgets/empty_state.dart';
import 'package:laporin/core/widgets/error_banner.dart';
import 'package:laporin/core/widgets/photo_picker_field.dart';
import 'package:laporin/features/auth/data/auth_providers.dart';
import 'package:laporin/features/claims/data/claim_providers.dart';
import 'package:laporin/features/claims/domain/claim_exception.dart';
import 'package:laporin/features/claims/presentation/claim_validators.dart';
import 'package:laporin/features/claims/presentation/widgets/claim_item_summary.dart';
import 'package:laporin/features/items/data/providers.dart';
import 'package:laporin/features/items/domain/item.dart';

class ClaimFormPage extends ConsumerStatefulWidget {
  const ClaimFormPage({super.key, required this.itemId});

  final int itemId;

  @override
  ConsumerState<ClaimFormPage> createState() => _ClaimFormPageState();
}

class _ClaimFormPageState extends ConsumerState<ClaimFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _messageController = TextEditingController();

  PickedImage? _evidence;
  bool _submitted = false;
  bool _saving = false;
  String? _error;
  Map<String, String> _fieldErrors = const {};

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  void _goBack() {
    if (_saving) {
      return;
    }
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.item(widget.itemId));
    }
  }

  void _clearFieldError(String field) {
    if (_fieldErrors.containsKey(field)) {
      _fieldErrors = {..._fieldErrors}..remove(field);
    }
  }

  void _onMessageChanged() {
    if (!_fieldErrors.containsKey('message')) {
      return;
    }
    setState(() => _clearFieldError('message'));
    _formKey.currentState?.validate();
  }

  Future<void> _submit(Item item) async {
    if (_saving) {
      return;
    }

    setState(() {
      _submitted = true;
      _error = null;
      _fieldErrors = const {};
    });

    if (!_formKey.currentState!.validate()) {
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _saving = true);

    try {
      await ref
          .read(claimRepositoryProvider)
          .submitClaim(
            itemId: item.id,
            message: _messageController.text.trim(),
            evidenceBytes: _evidence?.bytes,
            evidenceName: _evidence?.name,
          );
      ref.invalidate(myClaimsProvider);
      ref.invalidate(itemClaimsProvider(item.id));
      if (!mounted) {
        return;
      }
      final messenger = ScaffoldMessenger.of(context);
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(Routes.item(item.id));
      }
      messenger.showSnackBar(
        const SnackBar(content: Text('Klaim berhasil dikirim')),
      );
    } on ClaimException catch (error) {
      if (!mounted) {
        return;
      }
      final fields = error.fieldErrors;
      setState(() {
        _saving = false;
        _fieldErrors = {...fields};
        _error = fields.isEmpty ? error.message : null;
      });
      if (fields.isNotEmpty) {
        _formKey.currentState?.validate();
      }
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _saving = false;
        _error = 'Gagal mengirim klaim. Coba lagi.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = ref.watch(itemProvider(widget.itemId));
    final user = ref.watch(currentUserProvider);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: _goBack,
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: 'Kembali',
        ),
        title: const Text('Ajukan klaim'),
      ),
      body: SafeArea(
        top: false,
        child: item.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => Center(
            child: EmptyState(
              icon: Icons.error_outline_rounded,
              title: 'Gagal memuat barang',
              message: errorMessageFrom(
                error,
                fallback: 'Terjadi kesalahan saat mengambil data barang.',
              ),
              actionLabel: 'Coba lagi',
              onAction: () => ref.invalidate(itemProvider(widget.itemId)),
            ),
          ),
          data: (value) => _buildContent(value, user?.id),
        ),
      ),
    );
  }

  Widget _buildContent(Item? item, int? userId) {
    if (item == null) {
      return Center(
        child: EmptyState(
          icon: Icons.search_off_rounded,
          title: 'Barang tidak ditemukan',
          message:
              'Laporan ini mungkin sudah dihapus atau tautannya tidak valid.',
          actionLabel: 'Kembali',
          onAction: _goBack,
        ),
      );
    }

    if (item.type != ItemType.found) {
      return Center(
        child: EmptyState(
          icon: Icons.inventory_2_outlined,
          title: 'Barang ini tidak bisa diklaim',
          message: 'Klaim hanya bisa diajukan untuk barang temuan.',
          actionLabel: 'Kembali',
          onAction: _goBack,
        ),
      );
    }

    if (item.status != ItemStatus.open) {
      return Center(
        child: EmptyState(
          icon: Icons.lock_outline_rounded,
          title: 'Barang sudah tidak bisa diklaim',
          message: 'Barang ini sudah diklaim atau dikembalikan ke pemiliknya.',
          actionLabel: 'Kembali',
          onAction: _goBack,
        ),
      );
    }

    if (item.reporterId == userId) {
      return Center(
        child: EmptyState(
          icon: Icons.person_outline_rounded,
          title: 'Ini laporanmu sendiri',
          message: 'Kamu tidak bisa mengklaim barang yang kamu laporkan.',
          actionLabel: 'Kembali',
          onAction: _goBack,
        ),
      );
    }

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Form(
      key: _formKey,
      autovalidateMode: _submitted
          ? AutovalidateMode.onUserInteraction
          : AutovalidateMode.disabled,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClaimItemSummary(item: item),
            const SizedBox(height: 20),
            Text('Klaim barang ini', style: theme.textTheme.titleMedium),
            const SizedBox(height: 6),
            Text(
              'Jelaskan ciri-ciri barang agar pelapor yakin barang ini milikmu.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _messageController,
              enabled: !_saving,
              textCapitalization: TextCapitalization.sentences,
              minLines: 4,
              maxLines: 8,
              validator: (value) =>
                  validateClaimMessage(value) ?? _fieldErrors['message'],
              onChanged: (_) => _onMessageChanged(),
              decoration: const InputDecoration(
                labelText: 'Pesan klaim',
                hintText: 'Contoh: Ada stiker nama di bagian bawah dan goresan kecil di sisi kanan.',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Text('Foto bukti', style: theme.textTheme.titleMedium),
                const SizedBox(width: 8),
                Text(
                  'Opsional',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            PhotoPickerField(
              value: _evidence,
              enabled: !_saving,
              errorText: _fieldErrors['evidence'],
              onChanged: (image) {
                setState(() {
                  _evidence = image;
                  _clearFieldError('evidence');
                });
              },
            ),
            const SizedBox(height: 24),
            if (_error != null) ...[
              ErrorBanner(message: _error!),
              const SizedBox(height: 16),
            ],
            FilledButton(
              onPressed: _saving ? null : () => _submit(item),
              child: _saving
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: scheme.onPrimary,
                      ),
                    )
                  : const Text('Kirim klaim'),
            ),
          ],
        ),
      ),
    );
  }
}
