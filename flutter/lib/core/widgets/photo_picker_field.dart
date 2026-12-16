import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:laporin/core/media/image_validation.dart';
import 'package:laporin/core/media/media_providers.dart';
import 'package:laporin/core/media/picked_image.dart';

class PhotoPickerField extends ConsumerStatefulWidget {
  const PhotoPickerField({
    super.key,
    required this.value,
    required this.onChanged,
    this.enabled = true,
    this.errorText,
  });

  final PickedImage? value;
  final ValueChanged<PickedImage?> onChanged;
  final bool enabled;
  final String? errorText;

  @override
  ConsumerState<PhotoPickerField> createState() => _PhotoPickerFieldState();
}

class _PhotoPickerFieldState extends ConsumerState<PhotoPickerField> {
  bool _picking = false;
  String? _error;

  Future<void> _pick() async {
    if (_picking || !widget.enabled) {
      return;
    }
    FocusScope.of(context).unfocus();

    final source = await showModalBottomSheet<ImageSourceOption>(
      context: context,
      builder: (sheetContext) {
        final scheme = Theme.of(sheetContext).colorScheme;
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: Icon(
                    Icons.photo_camera_outlined,
                    color: scheme.primary,
                  ),
                  title: const Text('Kamera'),
                  subtitle: const Text('Ambil foto langsung'),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  onTap: () =>
                      Navigator.of(sheetContext).pop(ImageSourceOption.camera),
                ),
                ListTile(
                  leading: Icon(
                    Icons.photo_library_outlined,
                    color: scheme.primary,
                  ),
                  title: const Text('Galeri'),
                  subtitle: const Text('Pilih dari galeri'),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  onTap: () =>
                      Navigator.of(sheetContext).pop(ImageSourceOption.gallery),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (source == null || !mounted) {
      return;
    }

    setState(() {
      _picking = true;
      _error = null;
    });

    try {
      final picked = await ref
          .read(imagePickerServiceProvider)
          .pickImage(source);
      if (!mounted) {
        return;
      }
      if (picked == null) {
        setState(() => _picking = false);
        return;
      }
      final error = validatePickedImage(picked);
      setState(() {
        _picking = false;
        _error = error;
      });
      widget.onChanged(error == null ? picked : null);
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _picking = false;
        _error = 'Gagal mengambil foto. Coba lagi.';
      });
      widget.onChanged(null);
    }
  }

  void _remove() {
    setState(() => _error = null);
    widget.onChanged(null);
  }

  void _dismissError() {
    setState(() => _error = null);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final current = widget.value;
    final enabled = widget.enabled && !_picking;
    final errorMessage = _error ?? widget.errorText;

    if (current == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Material(
            color: scheme.primary.withValues(alpha: 0.04),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(
                color: errorMessage != null
                    ? scheme.error
                    : scheme.outlineVariant,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: enabled ? _pick : null,
              child: SizedBox(
                height: 132,
                width: double.infinity,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (_picking)
                      const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(strokeWidth: 2.4),
                      )
                    else
                      Icon(
                        Icons.add_photo_alternate_outlined,
                        size: 28,
                        color: scheme.primary,
                      ),
                    const SizedBox(height: 8),
                    Text(
                      _picking ? 'Memuat foto...' : 'Tambah foto',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: scheme.primary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'JPG, PNG, atau WEBP · maks. 5 MB',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (errorMessage != null) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(left: 4),
                    child: Text(
                      errorMessage,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.error,
                      ),
                    ),
                  ),
                ),
                if (_error != null)
                  TextButton(
                    onPressed: _dismissError,
                    child: const Text('Abaikan'),
                  ),
              ],
            ),
          ],
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            children: [
              Image.memory(
                current.bytes,
                width: double.infinity,
                height: 190,
                fit: BoxFit.cover,
                gaplessPlayback: true,
                errorBuilder: (context, error, stackTrace) => Container(
                  width: double.infinity,
                  height: 190,
                  color: scheme.surfaceContainerHighest,
                  child: Icon(
                    Icons.broken_image_outlined,
                    size: 36,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
              if (_picking)
                Positioned.fill(
                  child: ColoredBox(
                    color: Colors.black.withValues(alpha: 0.35),
                    child: const Center(
                      child: SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              Positioned(
                top: 8,
                right: 8,
                child: Material(
                  color: Colors.black.withValues(alpha: 0.55),
                  shape: const CircleBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: IconButton(
                    onPressed: widget.enabled && !_picking ? _remove : null,
                    icon: const Icon(
                      Icons.close_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                    tooltip: 'Hapus foto',
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: Text(
                current.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: enabled ? _pick : null,
              icon: const Icon(Icons.swap_horiz_rounded, size: 18),
              label: const Text('Ganti foto'),
            ),
          ],
        ),
        if (errorMessage != null) ...[
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Text(
              errorMessage,
              style: theme.textTheme.bodySmall?.copyWith(color: scheme.error),
            ),
          ),
        ],
      ],
    );
  }
}
