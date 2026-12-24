import 'dart:typed_data';

typedef DroppedImage = ({Uint8List bytes, String name});

class DropPasteListener {
  DropPasteListener({
    required void Function(List<DroppedImage>) onImages,
    required void Function(bool) onDragOver,
  });

  void attach() {}

  void detach() {}
}
