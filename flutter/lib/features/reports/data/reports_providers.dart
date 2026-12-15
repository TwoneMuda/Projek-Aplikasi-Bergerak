import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:laporin/features/reports/data/image_picker_service.dart';

final imagePickerServiceProvider = Provider<ImagePickerService>(
  (ref) => const DeviceImagePickerService(),
);
