import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

typedef DroppedImage = ({Uint8List bytes, String name});

class DropPasteListener {
  DropPasteListener({
    required this.onImages,
    required this.onDragOver,
  });

  final void Function(List<DroppedImage>) onImages;
  final void Function(bool) onDragOver;

  JSFunction? _dragOverFn;
  JSFunction? _dragLeaveFn;
  JSFunction? _dropFn;
  JSFunction? _pasteFn;

  void attach() {
    if (_dragOverFn != null) return;

    _dragOverFn = ((web.Event event) {
      event.preventDefault();
      onDragOver(true);
    }).toJS;

    _dragLeaveFn = ((web.Event event) {
      onDragOver(false);
    }).toJS;

    _dropFn = ((web.Event event) {
      event.preventDefault();
      onDragOver(false);
      final dragEvent = event as web.DragEvent;
      final files = dragEvent.dataTransfer?.files;
      if (files != null && files.length > 0) {
        _processFileList(files);
      }
    }).toJS;

    _pasteFn = ((web.Event event) {
      final clipEvent = event as web.ClipboardEvent;
      final files = clipEvent.clipboardData?.files;
      if (files != null && files.length > 0) {
        _processFileList(files);
      }
    }).toJS;

    web.document.addEventListener('dragover', _dragOverFn!);
    web.document.addEventListener('dragleave', _dragLeaveFn!);
    web.document.addEventListener('drop', _dropFn!);
    web.document.addEventListener('paste', _pasteFn!);
  }

  void detach() {
    if (_dragOverFn != null) {
      web.document.removeEventListener('dragover', _dragOverFn!);
      _dragOverFn = null;
    }
    if (_dragLeaveFn != null) {
      web.document.removeEventListener('dragleave', _dragLeaveFn!);
      _dragLeaveFn = null;
    }
    if (_dropFn != null) {
      web.document.removeEventListener('drop', _dropFn!);
      _dropFn = null;
    }
    if (_pasteFn != null) {
      web.document.removeEventListener('paste', _pasteFn!);
      _pasteFn = null;
    }
  }

  Future<void> _processFileList(web.FileList files) async {
    final result = <DroppedImage>[];
    for (var i = 0; i < files.length; i++) {
      final file = files.item(i);
      if (file == null || !file.type.startsWith('image/')) continue;
      final buffer = await file.arrayBuffer().toDart;
      final bytes = buffer.toDart.asUint8List();
      final name = file.name.isNotEmpty ? file.name : 'pasted-image.png';
      result.add((bytes: bytes, name: name));
    }
    if (result.isNotEmpty) {
      onImages(result);
    }
  }
}
