import 'package:laporin/core/media/image_validation.dart';
import 'package:laporin/core/media/picked_image.dart';

const maxReportImageBytes = maxImageBytes;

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
  return validatePickedImage(image);
}
