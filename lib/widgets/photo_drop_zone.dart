import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'drop_paste_listener.dart';

class PhotoDropZone extends StatefulWidget {
  const PhotoDropZone({
    super.key,
    required this.onPickTap,
    required this.onImages,
    this.busy = false,
    this.height = 150,
    this.preview,
  });

  final VoidCallback onPickTap;
  final void Function(List<DroppedImage> images) onImages;
  final bool busy;
  final double height;
  final Widget? preview;

  @override
  State<PhotoDropZone> createState() => _PhotoDropZoneState();
}

class _PhotoDropZoneState extends State<PhotoDropZone> {
  late final DropPasteListener _listener;
  bool _isDragging = false;

  @override
  void initState() {
    super.initState();
    _listener = DropPasteListener(
      onImages: (images) {
        if (!widget.busy && images.isNotEmpty) {
          widget.onImages(images);
        }
      },
      onDragOver: (dragging) {
        if (mounted && _isDragging != dragging) {
          setState(() => _isDragging = dragging);
        }
      },
    )..attach();
  }

  @override
  void dispose() {
    _listener.detach();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: widget.busy ? null : widget.onPickTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        height: widget.height,
        width: double.infinity,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: _isDragging
              ? AppColors.secondaryContainer
              : AppColors.surfaceContainer,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: _isDragging
                ? AppColors.primaryStrong
                : AppColors.outlineVariant,
            width: _isDragging ? 2 : 1,
          ),
        ),
        child: widget.busy
            ? const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    SizedBox(height: 8),
                    Text(
                      '업로드 중...',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              )
            : widget.preview ??
                const Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.add_photo_alternate_outlined,
                          size: 40,
                          color: AppColors.primaryStrong,
                        ),
                        SizedBox(height: 8),
                        Text(
                          '사진 아이콘을 눌러 선택하거나,\n사진을 여기로 드래그하거나 붙여넣기(Ctrl+V) 해주세요.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.onSurfaceVariant,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
      ),
    );
  }
}
