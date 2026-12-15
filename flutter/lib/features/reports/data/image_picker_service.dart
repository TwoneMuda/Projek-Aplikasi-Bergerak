import 'package:image_picker/image_picker.dart';
import 'package:laporin/features/reports/domain/picked_image.dart';

abstract interface class ImagePickerService {
  Future<PickedImage?> pickImage(ImageSourceOption source);
}

class DeviceImagePickerService implements ImagePickerService {
  const DeviceImagePickerService();

  @override
  Future<PickedImage?> pickImage(ImageSourceOption source) async {
    final picker = ImagePicker();
    final file = await picker.pickImage(
      source: source == ImageSourceOption.camera
          ? ImageSource.camera
          : ImageSource.gallery,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 85,
    );
    if (file == null) {
      return null;
    }
    return PickedImage(bytes: await file.readAsBytes(), name: file.name);
  }
}
