import 'package:laporin/core/media/image_validation.dart';
import 'package:laporin/core/media/picked_image.dart';

String? validateClaimMessage(String? value) {
  final message = value?.trim() ?? '';
  if (message.isEmpty) {
    return 'Pesan klaim wajib diisi';
  }
  if (message.length > 1000) {
    return 'Pesan klaim maksimal 1000 karakter';
  }
  return null;
}

String? validateClaimEvidence(PickedImage? image) {
  return validatePickedImage(image);
}
