import 'dart:typed_data';

class PickedFile {
  const PickedFile({required this.name, required this.size, this.bytes});

  final String name;
  final int size;
  final Uint8List? bytes;

  bool get tooLarge => bytes == null;
}
