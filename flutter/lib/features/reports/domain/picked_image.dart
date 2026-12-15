import 'dart:typed_data';

enum ImageSourceOption { camera, gallery }

class PickedImage {
  const PickedImage({required this.bytes, required this.name});

  final Uint8List bytes;
  final String name;
}
