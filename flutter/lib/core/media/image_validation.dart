import 'package:laporin/core/media/picked_image.dart';

const maxImageBytes = 5 * 1024 * 1024;
const _allowedImageExtensions = {'jpg', 'jpeg', 'png', 'webp'};

String? validatePickedImage(PickedImage? image) {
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
  if (image.bytes.length > maxImageBytes) {
    return 'Ukuran foto maksimal 5 MB';
  }
  return null;
}
