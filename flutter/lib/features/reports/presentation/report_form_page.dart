import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:laporin/app/routes.dart';
import 'package:laporin/core/errors/app_exception.dart';
import 'package:laporin/core/utils/formatters.dart';
import 'package:laporin/core/widgets/error_banner.dart';
import 'package:laporin/features/items/data/providers.dart';
import 'package:laporin/features/items/domain/category.dart';
import 'package:laporin/features/items/domain/item.dart';
import 'package:laporin/features/items/domain/item_draft.dart';
import 'package:laporin/features/items/domain/item_exception.dart';
import 'package:laporin/features/items/presentation/item_style.dart';
import 'package:laporin/core/media/picked_image.dart';
import 'package:laporin/core/widgets/photo_picker_field.dart';
import 'package:laporin/features/reports/presentation/report_validators.dart';

class ReportFormPage extends ConsumerStatefulWidget {
  const ReportFormPage({super.key});

  @override
  ConsumerState<ReportFormPage> createState() => _ReportFormPageState();
}

class _ReportFormPageState extends ConsumerState<ReportFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _locationController = TextEditingController();
  final _dateController = TextEditingController();
  final _descriptionController = TextEditingController();

  ItemType? _type;
  int? _categoryId;
  DateTime? _date;
  PickedImage? _image;

  bool _submitted = false;
  bool _saving = false;
  String? _error;
  Map<String, String> _fieldErrors = const {};

  @override
  void dispose() {
    _titleController.dispose();
    _locationController.dispose();
    _dateController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  String get _locationLabel => switch (_type) {
    ItemType.lost => 'Lokasi terakhir terlihat',
    ItemType.found => 'Lokasi ditemukan',
    null => 'Lokasi',
  };

  String get _dateLabel => switch (_type) {
    ItemType.lost => 'Tanggal hilang',
    ItemType.found => 'Tanggal ditemukan',
    null => 'Tanggal kejadian',
  };

  void _goBack() {
    if (_saving) {
      return;
    }
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.home);
    }
  }

  void _clearFieldError(String field) {
    if (_fieldErrors.containsKey(field)) {
      _fieldErrors = {..._fieldErrors}..remove(field);
    }
  }

  void _onFieldChanged(String field) {
    if (!_fieldErrors.containsKey(field)) {
      return;
    }
    setState(() => _clearFieldError(field));
    _formKey.currentState?.validate();
  }

  void _selectType(ItemType type) {
    if (_saving) {
      return;
    }
    setState(() {
      _type = type;
      _clearFieldError('type');
    });
  }

  Future<void> _pickDate() async {
    if (_saving) {
      return;
    }
    FocusScope.of(context).unfocus();

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final current = _date;
    final initialDate = current != null && current.isAfter(today)
        ? today
        : current ?? today;

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2020),
      lastDate: today,
      helpText: 'Pilih tanggal',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );
    if (picked == null || !mounted) {
      return;
    }

    setState(() {
      _date = picked;
      _dateController.text = formatDate(picked);
      _clearFieldError('date');
    });
    if (_submitted) {
      _formKey.currentState?.validate();
    }
  }

  Future<void> _submit() async {
    if (_saving) {
      return;
    }

    setState(() {
      _submitted = true;
      _error = null;
      _fieldErrors = const {};
    });

    final formValid = _formKey.currentState!.validate();
    if (!formValid || _type == null) {
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _saving = true);

    try {
      final item = await ref
          .read(itemRepositoryProvider)
          .createItem(
            ItemDraft(
              type: _type!,
              categoryId: _categoryId!,
              title: _titleController.text.trim(),
              description: _descriptionController.text.trim(),
              location: _locationController.text.trim(),
              date: _date!,
              imageBytes: _image?.bytes,
              imageName: _image?.name,
            ),
          );
      ref.invalidate(itemsProvider);
      ref.invalidate(myItemsProvider);
      if (!mounted) {
        return;
      }
      final messenger = ScaffoldMessenger.of(context);
      context.pushReplacement(Routes.item(item.id));
      messenger.showSnackBar(
        const SnackBar(content: Text('Laporan berhasil dibuat')),
      );
    } on ItemException catch (error) {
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
        _error = 'Gagal mengirim laporan. Coba lagi.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final typeError =
        _fieldErrors['type'] ??
        (_submitted && _type == null ? 'Jenis laporan wajib dipilih' : null);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: _goBack,
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: 'Kembali',
        ),
        title: const Text('Lapor barang'),
      ),
      body: SafeArea(
        top: false,
        child: Form(
          key: _formKey,
          autovalidateMode: _submitted
              ? AutovalidateMode.onUserInteraction
              : AutovalidateMode.disabled,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Isi detail barang yang hilang atau kamu temukan.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 20),
                Text('Jenis laporan', style: theme.textTheme.titleMedium),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _TypeOption(
                        type: ItemType.lost,
                        title: 'Barang hilang',
                        subtitle: 'Aku kehilangan',
                        icon: Icons.search_rounded,
                        selected: _type == ItemType.lost,
                        onTap: () => _selectType(ItemType.lost),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _TypeOption(
                        type: ItemType.found,
                        title: 'Barang temuan',
                        subtitle: 'Aku menemukan',
                        icon: Icons.inventory_2_outlined,
                        selected: _type == ItemType.found,
                        onTap: () => _selectType(ItemType.found),
                      ),
                    ),
                  ],
                ),
                if (typeError != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
                    child: Text(
                      typeError,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.error,
                      ),
                    ),
                  ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _titleController,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.next,
                  validator: (value) =>
                      validateReportTitle(value) ?? _fieldErrors['title'],
                  onChanged: (_) => _onFieldChanged('title'),
                  decoration: const InputDecoration(
                    labelText: 'Judul laporan',
                    hintText: 'Contoh: Dompet kulit hitam',
                    prefixIcon: Icon(Icons.title_rounded),
                  ),
                ),
                const SizedBox(height: 14),
                _CategoryField(
                  value: _categoryId,
                  errorText: _fieldErrors['categoryId'],
                  onChanged: (value) {
                    setState(() {
                      _categoryId = value;
                      _clearFieldError('categoryId');
                    });
                    _formKey.currentState?.validate();
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _locationController,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.next,
                  validator: (value) =>
                      validateReportLocation(value) ?? _fieldErrors['location'],
                  onChanged: (_) => _onFieldChanged('location'),
                  decoration: InputDecoration(
                    labelText: _locationLabel,
                    hintText: 'Contoh: Kantin Gedung B',
                    prefixIcon: const Icon(Icons.place_outlined),
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _dateController,
                  readOnly: true,
                  onTap: _pickDate,
                  validator: (_) => _date == null
                      ? 'Tanggal wajib diisi'
                      : _fieldErrors['date'],
                  decoration: InputDecoration(
                    labelText: _dateLabel,
                    hintText: 'Pilih tanggal',
                    prefixIcon: const Icon(Icons.event_outlined),
                    suffixIcon: const Icon(Icons.calendar_month_outlined),
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _descriptionController,
                  textCapitalization: TextCapitalization.sentences,
                  minLines: 4,
                  maxLines: 7,
                  validator: (value) =>
                      validateReportDescription(value) ??
                      _fieldErrors['description'],
                  onChanged: (_) => _onFieldChanged('description'),
                  decoration: const InputDecoration(
                    labelText: 'Deskripsi',
                    hintText: 'Jelaskan ciri-ciri, warna, atau isi barang',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Text('Foto barang', style: theme.textTheme.titleMedium),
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
                  value: _image,
                  enabled: !_saving,
                  errorText: _fieldErrors['image'],
                  onChanged: (image) {
                    _clearFieldError('image');
                    setState(() => _image = image);
                  },
                ),
                const SizedBox(height: 24),
                if (_error != null) ...[
                  ErrorBanner(message: _error!),
                  const SizedBox(height: 16),
                ],
                FilledButton(
                  onPressed: _saving ? null : _submit,
                  child: _saving
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: scheme.onPrimary,
                          ),
                        )
                      : const Text('Kirim laporan'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TypeOption extends StatelessWidget {
  const _TypeOption({
    required this.type,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final ItemType type;
  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final accent = type.color;

    return Material(
      color: selected ? accent.withValues(alpha: 0.1) : theme.cardTheme.color,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: selected ? accent : scheme.outlineVariant,
          width: selected ? 1.6 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: selected ? accent : accent.withValues(alpha: 0.14),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      icon,
                      size: 19,
                      color: selected ? Colors.white : accent,
                    ),
                  ),
                  const Spacer(),
                  if (selected)
                    Icon(Icons.check_circle_rounded, size: 20, color: accent),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontSize: 15,
                  color: selected ? accent : scheme.onSurface,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryField extends ConsumerWidget {
  const _CategoryField({
    required this.value,
    required this.onChanged,
    this.errorText,
  });

  final int? value;
  final ValueChanged<int?> onChanged;
  final String? errorText;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final categories = ref.watch(categoriesProvider);
    final list = categories.value ?? const <Category>[];
    final String hint;
    if (categories.isLoading && list.isEmpty) {
      hint = 'Memuat kategori...';
    } else if (categories.hasError && list.isEmpty) {
      hint = 'Kategori belum tersedia';
    } else {
      hint = 'Pilih kategori';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButtonFormField<int>(
          initialValue: value,
          isExpanded: true,
          validator: (selected) =>
              selected == null ? 'Kategori wajib dipilih' : null,
          onChanged: list.isEmpty ? null : onChanged,
          decoration: InputDecoration(
            labelText: 'Kategori',
            prefixIcon: const Icon(Icons.category_outlined),
            errorText: errorText,
          ),
          hint: Text(hint),
          items: [
            for (final category in list)
              DropdownMenuItem<int>(
                value: category.id,
                child: Row(
                  children: [
                    Icon(
                      category.kind.icon,
                      size: 18,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        category.name,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        if (categories.hasError && list.isEmpty)
          Padding(
            padding: const EdgeInsets.only(left: 4, top: 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    errorMessageFrom(
                      categories.error,
                      fallback: 'Gagal memuat kategori. Coba lagi.',
                    ),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.error,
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
      ],
    );
  }
}
