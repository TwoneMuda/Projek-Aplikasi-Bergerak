import 'package:laporin/features/reports/domain/picked_image.dart';

const maxReportImageBytes = 5 * 1024 * 1024;
const _allowedImageExtensions = {'jpg', 'jpeg', 'png', 'webp'};

String? validateReportTitle(String? value) {
  final title = value?.trim() ?? '';
  if (title.isEmpty) {
    return 'Judul wajib diisi';
  }
  if (title.length > 255) {
    return 'Judul maksimal 255 karakter';
  }
  return null;
}

String? validateReportDescription(String? value) {
  final description = value?.trim() ?? '';
  if (description.isEmpty) {
    return 'Deskripsi wajib diisi';
  }
  if (description.length > 5000) {
    return 'Deskripsi maksimal 5000 karakter';
  }
  return null;
}

String? validateReportLocation(String? value) {
  final location = value?.trim() ?? '';
  if (location.isEmpty) {
    return 'Lokasi wajib diisi';
  }
  if (location.length > 255) {
    return 'Lokasi maksimal 255 karakter';
  }
  return null;
}

String? validateReportImage(PickedImage? image) {
  if (image == null) {
    return null;
  }

  final name = image.name.trim();
  final dotIndex = name.lastIndexOf('.');
  final extension = dotIndex == -1
      ? ''
      : name.substring(dotIndex + 1).toLowerCase();
  if (!_allowedImageExtensions.contains(extension)) {
    return 'Format foto harus JPG, PNG, atau WEBP';
  }
  if (image.bytes.length > maxReportImageBytes) {
    return 'Ukuran foto maksimal 5 MB';
  }
  return null;
}
