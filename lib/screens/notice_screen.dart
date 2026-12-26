import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../core/api_client.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/app_image.dart';
import '../widgets/drop_paste_listener.dart';
import '../widgets/image_lightbox.dart';
import '../widgets/notice_filter_dialog.dart';
import '../widgets/photo_drop_zone.dart';
import '../widgets/responsive_dialog.dart';
import '../widgets/web_dialog_helper.dart';

class NoticeBadgeChip extends StatelessWidget {
  const NoticeBadgeChip({
    super.key,
    required this.label,
    this.isPinned = false,
    this.category,
  });

  final String label;
  final bool isPinned;
  final NoticeCategory? category;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = isPinned
        ? (AppColors.primaryStrong, Colors.white)
        : switch (category) {
            NoticeCategory.reservation => (
                AppColors.secondaryContainer,
                AppColors.onSecondaryContainer,
              ),
            NoticeCategory.rules => (
                AppColors.tertiaryContainer,
                AppColors.onTertiaryContainer,
              ),
            NoticeCategory.facility => (
                AppColors.surfaceContainerHigh,
                AppColors.onSurface,
              ),
            _ => (AppColors.surfaceContainer, AppColors.onSurfaceVariant),
          };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isPinned) ...[
            const Icon(Icons.push_pin, size: 12, color: Colors.white),
            const SizedBox(width: 3),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

class NoticeScreen extends ConsumerStatefulWidget {
  const NoticeScreen({super.key});

  @override
  ConsumerState<NoticeScreen> createState() => _NoticeScreenState();
}

class _NoticeScreenState extends ConsumerState<NoticeScreen> {
  final _searchCtrl = TextEditingController();
  NoticeFilterOptions _filter = const NoticeFilterOptions();

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) {
        ref.read(noticesProvider.notifier).refreshFromApi();
      }
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _openCreateDialog() async {
    final saved = await NoticeEditorDialog.show(context);
    if (saved != null && mounted) {
      ref.read(selectedNoticeIdProvider.notifier).select(saved.id);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('공지사항을 등록했어요.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final allNotices = ref.watch(noticesProvider);
    final role = ref.watch(roleProvider);
    final selectedId = ref.watch(selectedNoticeIdProvider);
    final filtered = _filter.apply(allNotices, query: _searchCtrl.text);
    final width = MediaQuery.sizeOf(context).width;
    final isSplit = width >= 1024;
    final isCompact = width < 768;

    final selected = filtered.isEmpty
        ? null
        : filtered.firstWhere(
            (n) => n.id == selectedId,
            orElse: () => filtered.first,
          );

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: isCompact ? 16 : 52,
        vertical: isCompact ? 18 : 32,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: isCompact ? width - 32 : 520,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '파티룸 · 안내 사항',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryStrong,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '공지사항',
                      style: TextStyle(
                        fontSize: isCompact ? 24 : 29,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      '예약 안내, 이용 수칙, 시설 공지를 한눈에 확인해요.',
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (role == UserRole.admin) ...[
                OutlinedButton.icon(
                  onPressed: () => context.go('/admin?tab=notices'),
                  icon: const Icon(Icons.settings_outlined, size: 16),
                  label: const Text('공지 관리'),
                ),
                FilledButton.icon(
                  onPressed: _openCreateDialog,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('새 공지 작성'),
                ),
              ],
            ],
          ),
          const SizedBox(height: 20),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: isSplit ? 4 : 1,
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.surfaceLowest,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: AppColors.outlineVariant),
                    ),
                    padding: EdgeInsets.all(isCompact ? 12 : 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                key: const Key('notice-search-field'),
                                controller: _searchCtrl,
                                onChanged: (_) => setState(() {}),
                                decoration: InputDecoration(
                                  hintText: '제목, 내용, 작성자로 검색',
                                  prefixIcon: const Icon(Icons.search),
                                  suffixIcon: _searchCtrl.text.isNotEmpty
                                      ? IconButton(
                                          tooltip: '검색어 지우기',
                                          icon: const Icon(Icons.close),
                                          onPressed: () {
                                            _searchCtrl.clear();
                                            setState(() {});
                                          },
                                        )
                                      : null,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Badge(
                              isLabelVisible: _filter.hasActiveFilters,
                              label: Text('${_filter.activeCount}'),
                              child: IconButton.outlined(
                                tooltip: '공지사항 필터',
                                onPressed: () async {
                                  final next = await NoticeFilterDialog.show(
                                    context,
                                    initialOptions: _filter,
                                  );
                                  if (next != null && mounted) {
                                    setState(() => _filter = next);
                                  }
                                },
                                icon: const Icon(Icons.tune),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Text(
                              '공지 ${filtered.length}건',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const Spacer(),
                            if (filtered.any((n) => n.isPinned))
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.secondaryContainer,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '중요 ${filtered.where((n) => n.isPinned).length}건',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.onSecondaryContainer,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        const Divider(height: 1),
                        const SizedBox(height: 10),
                        Expanded(
                          child: filtered.isEmpty
                              ? Center(
                                  child: SingleChildScrollView(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Text(
                                          '조건에 맞는 공지사항이 없습니다.',
                                          style: TextStyle(
                                            fontSize: 14,
                                            color: AppColors.onSurfaceVariant,
                                          ),
                                        ),
                                        if (_filter.hasActiveFilters ||
                                            _searchCtrl.text
                                                .trim()
                                                .isNotEmpty) ...[
                                          const SizedBox(height: 10),
                                          OutlinedButton.icon(
                                            onPressed: () {
                                              _searchCtrl.clear();
                                              setState(() {
                                                _filter =
                                                    const NoticeFilterOptions();
                                              });
                                            },
                                            icon: const Icon(
                                              Icons.restart_alt,
                                              size: 16,
                                            ),
                                            label: const Text('필터 초기화'),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                )
                              : ListView.separated(
                                  itemCount: filtered.length,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(height: 8),
                                  itemBuilder: (context, index) {
                                    final item = filtered[index];
                                    final isSelected =
                                        isSplit && selected?.id == item.id;
                                    return InkWell(
                                      borderRadius: BorderRadius.circular(16),
                                      onTap: () {
                                        ref
                                            .read(selectedNoticeIdProvider
                                                .notifier)
                                            .select(item.id);
                                        if (!isSplit) {
                                          context.go('/notices/${item.id}');
                                        }
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.all(14),
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? AppColors.surfaceContainerHigh
                                              : item.isPinned
                                                  ? AppColors.secondaryContainer
                                                      .withValues(alpha: 0.35)
                                                  : AppColors.surfaceContainer,
                                          borderRadius:
                                              BorderRadius.circular(16),
                                          border: Border.all(
                                            color: isSelected
                                                ? AppColors.primaryStrong
                                                : AppColors.outlineVariant,
                                          ),
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Wrap(
                                              spacing: 6,
                                              runSpacing: 4,
                                              children: [
                                                if (item.isPinned)
                                                  const NoticeBadgeChip(
                                                    label: '중요',
                                                    isPinned: true,
                                                  ),
                                                NoticeBadgeChip(
                                                  label:
                                                      item.displayCategoryLabel,
                                                  category: item.category,
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 8),
                                            Text(
                                              item.title,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.onSurface,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              item.content,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color:
                                                    AppColors.onSurfaceVariant,
                                              ),
                                            ),
                                            const SizedBox(height: 8),
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    '${item.authorName} · ${item.formattedCreatedAt}',
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      fontSize: 11,
                                                      color: AppColors
                                                          .onSurfaceVariant,
                                                    ),
                                                  ),
                                                ),
                                                if (item
                                                    .photoAssets.isNotEmpty) ...[
                                                  const Icon(
                                                    Icons.image_outlined,
                                                    size: 14,
                                                    color: AppColors
                                                        .onSurfaceVariant,
                                                  ),
                                                  const SizedBox(width: 2),
                                                  Text(
                                                    '${item.photoAssets.length}',
                                                    style: const TextStyle(
                                                      fontSize: 11,
                                                      color: AppColors
                                                          .onSurfaceVariant,
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (isSplit && selected != null) ...[
                  const SizedBox(width: 24),
                  Expanded(
                    flex: 6,
                    child: NoticeDetailCard(notice: selected),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class NoticeDetailScreen extends ConsumerStatefulWidget {
  const NoticeDetailScreen({super.key, required this.noticeId});

  final String noticeId;

  @override
  ConsumerState<NoticeDetailScreen> createState() => _NoticeDetailScreenState();
}

class _NoticeDetailScreenState extends ConsumerState<NoticeDetailScreen> {
  NoticeItem? _fetched;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    final existing = ref
        .read(noticesProvider)
        .where((n) => n.id == widget.noticeId)
        .firstOrNull;
    if (existing == null) {
      _loading = true;
      Future.microtask(() async {
        final detail = await ref
            .read(noticesProvider.notifier)
            .fetchDetailAsync(widget.noticeId);
        if (mounted) {
          setState(() {
            _fetched = detail;
            _loading = false;
          });
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final notices = ref.watch(noticesProvider);
    final notice =
        notices.where((n) => n.id == widget.noticeId).firstOrNull ?? _fetched;
    final isCompact = MediaQuery.sizeOf(context).width < 768;

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: isCompact ? 16 : 52,
        vertical: isCompact ? 18 : 32,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 920),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => context.go('/notices'),
                  icon: const Icon(Icons.chevron_left, size: 18),
                  label: const Text('공지 목록으로'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primaryStrong,
                    padding: EdgeInsets.zero,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (_loading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (notice == null)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(28),
                    child: Text(
                      '공지사항을 찾을 수 없습니다.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.onSurfaceVariant),
                    ),
                  ),
                )
              else
                NoticeDetailCard(notice: notice, expandScroll: false),
            ],
          ),
        ),
      ),
    );
  }
}

class NoticeDetailCard extends ConsumerWidget {
  const NoticeDetailCard({
    super.key,
    required this.notice,
    this.expandScroll = true,
  });

  final NoticeItem notice;
  final bool expandScroll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(roleProvider);
    final validPhotos =
        notice.photoAssets.map((e) => e.trim()).where((e) => e.isNotEmpty).toList();

    final bodyContent = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (notice.isPinned)
              const NoticeBadgeChip(label: '중요 고정', isPinned: true),
            NoticeBadgeChip(
              label: notice.displayCategoryLabel,
              category: notice.category,
            ),
            if (notice.isEdited)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  '수정됨',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        SelectableText(
          notice.title,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            color: AppColors.onSurface,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          runSpacing: 4,
          children: [
            Text(
              '작성자 ${notice.authorName}',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.onSurfaceVariant,
              ),
            ),
            Text(
              '작성 ${notice.formattedCreatedAt}',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.onSurfaceVariant,
              ),
            ),
            if (notice.isEdited)
              Text(
                '수정 ${notice.formattedUpdatedAt}',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        const Divider(height: 1),
        const SizedBox(height: 18),
        SelectableText(
          notice.content,
          style: const TextStyle(
            fontSize: 15,
            height: 1.65,
            color: AppColors.onSurface,
          ),
        ),
        if (validPhotos.isNotEmpty) ...[
          const SizedBox(height: 22),
          Text(
            '첨부 사진 ${validPhotos.length}장',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          if (validPhotos.length == 1)
            Semantics(
              button: true,
              label: '공지 사진 1 크게 보기',
              child: Material(
                color: AppColors.surfaceContainer,
                borderRadius: BorderRadius.circular(14),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => ImageLightbox.show(
                    context,
                    images: validPhotos,
                    initialIndex: 0,
                  ),
                  child: AspectRatio(
                    aspectRatio: 4 / 3,
                    child: AppImage(
                      source: validPhotos.first,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: validPhotos.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 4 / 3,
              ),
              itemBuilder: (context, index) => Semantics(
                button: true,
                label: '공지 사진 ${index + 1} 크게 보기',
                child: Material(
                  color: AppColors.surfaceContainer,
                  borderRadius: BorderRadius.circular(14),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => ImageLightbox.show(
                      context,
                      images: validPhotos,
                      initialIndex: index,
                    ),
                    child: AppImage(
                      source: validPhotos[index],
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
            ),
        ],
        if (role == UserRole.admin) ...[
          const SizedBox(height: 22),
          const Divider(height: 1),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () async {
                  final edited = await NoticeEditorDialog.show(
                    context,
                    initial: notice,
                  );
                  if (edited != null && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('공지사항을 수정했어요.')),
                    );
                  }
                },
                icon: const Icon(Icons.edit_outlined, size: 16),
                label: const Text('수정'),
              ),
              OutlinedButton.icon(
                onPressed: () async {
                  final confirmed = await confirmDeleteNotice(context, notice);
                  if (!confirmed || !context.mounted) return;
                  try {
                    await ref
                        .read(noticesProvider.notifier)
                        .deleteNoticeAsync(notice.id);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('공지사항을 삭제했어요.')),
                      );
                      if (GoRouterState.of(context)
                          .uri
                          .path
                          .startsWith('/notices/')) {
                        context.go('/notices');
                      }
                    }
                  } on ApiException catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(e.message)),
                      );
                    }
                  }
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red.shade700,
                ),
                icon: const Icon(Icons.delete_outline, size: 16),
                label: const Text('삭제'),
              ),
            ],
          ),
        ],
      ],
    );

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceLowest,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.outlineVariant),
      ),
      padding: const EdgeInsets.all(24),
      child: expandScroll ? SingleChildScrollView(child: bodyContent) : bodyContent,
    );
  }
}

Future<bool> confirmDeleteNotice(
  BuildContext context,
  NoticeItem notice,
) async {
  final result = await showWebDialog<bool>(
    context: context,
    builder: (ctx) => ResponsiveAlertDialog(
      maxContentWidth: 420,
      title: const Text('공지사항 삭제'),
      content: Text("'${notice.title}' 공지사항을 삭제할까요?"),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('취소'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          child: const Text('삭제'),
        ),
      ],
    ),
  );
  return result == true;
}

class NoticeEditorDialog extends ConsumerStatefulWidget {
  const NoticeEditorDialog({super.key, this.initial});

  final NoticeItem? initial;

  static Future<NoticeItem?> show(
    BuildContext context, {
    NoticeItem? initial,
  }) {
    return showWebDialog<NoticeItem>(
      context: context,
      builder: (_) => NoticeEditorDialog(initial: initial),
    );
  }

  @override
  ConsumerState<NoticeEditorDialog> createState() => _NoticeEditorDialogState();
}

class _NoticeEditorDialogState extends ConsumerState<NoticeEditorDialog> {
  static const _maxPhotos = 4;

  late final TextEditingController _titleCtrl;
  late final TextEditingController _contentCtrl;
  late NoticeCategory _category;
  late bool _isPinned;
  late List<String> _photos;
  bool _isUploading = false;
  bool _isSubmitting = false;
  String? _error;

  bool get _isEditing => widget.initial != null;

  @override
  void initState() {
    super.initState();
    final init = widget.initial;
    _titleCtrl = TextEditingController(text: init?.title ?? '');
    _contentCtrl = TextEditingController(text: init?.content ?? '');
    _category = init?.category ?? NoticeCategory.general;
    _isPinned = init?.isPinned ?? false;
    _photos = [...(init?.photoAssets ?? const <String>[])];
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _contentCtrl.dispose();
    super.dispose();
  }

  Future<void> _uploadMany(Iterable<DroppedImage> images) async {
    final remaining = _maxPhotos - _photos.length;
    if (remaining <= 0) return;
    final batch = images.take(remaining).toList();
    if (batch.isEmpty) return;

    setState(() => _isUploading = true);
    final uploaded = <String>[];
    for (final img in batch) {
      String? url;
      try {
        url = await ref.read(uploadRepositoryProvider).uploadImage(
              bytes: img.bytes,
              filename: img.name,
            );
      } catch (_) {}
      uploaded.add(url ?? 'data:image/jpeg;base64,${base64Encode(img.bytes)}');
    }
    if (mounted) {
      setState(() {
        _photos.addAll(uploaded);
        _isUploading = false;
      });
    }
  }

  Future<void> _pickPhotos() async {
    try {
      final picker = ImagePicker();
      final files = await picker.pickMultiImage();
      if (files.isEmpty) return;
      final remaining = _maxPhotos - _photos.length;
      final items = <DroppedImage>[];
      for (final file in files.take(remaining)) {
        items.add((bytes: await file.readAsBytes(), name: file.name));
      }
      await _uploadMany(items);
    } catch (_) {
      if (mounted) {
        setState(() => _isUploading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('사진을 불러오지 못했습니다.')),
        );
      }
    }
  }

  String _stripZeroWidth(String raw) =>
      raw.replaceAll('\u200b', '').replaceAll('\u200c', '').replaceAll('\u200d', '').trim();

  Future<void> _save() async {
    final title = _stripZeroWidth(_titleCtrl.text);
    final content = _stripZeroWidth(_contentCtrl.text);
    if (title.isEmpty) {
      setState(() => _error = '제목을 입력해 주세요.');
      return;
    }
    if (content.isEmpty) {
      setState(() => _error = '내용을 입력해 주세요.');
      return;
    }
    setState(() {
      _error = null;
      _isSubmitting = true;
    });
    try {
      final notifier = ref.read(noticesProvider.notifier);
      final saved = _isEditing
          ? await notifier.updateNoticeAsync(
              widget.initial!.id,
              title: title,
              content: _contentCtrl.text.trim(),
              category: _category,
              isPinned: _isPinned,
              photoAssets: List<String>.from(_photos),
            )
          : await notifier.createNoticeAsync(
              title: title,
              content: _contentCtrl.text.trim(),
              category: _category,
              isPinned: _isPinned,
              photoAssets: List<String>.from(_photos),
            );
      if (mounted) {
        Navigator.of(context).pop(saved);
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _isSubmitting = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = '공지사항을 저장하지 못했습니다.';
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ResponsiveAlertDialog(
      maxContentWidth: 580,
      title: Text(_isEditing ? '공지사항 수정' : '새 공지 작성'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            key: const Key('notice-editor-title'),
            controller: _titleCtrl,
            maxLength: 160,
            decoration: const InputDecoration(
              labelText: '제목',
              hintText: '공지 제목을 입력해 주세요.',
              counterText: '',
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            '카테고리',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          ResponsiveChipGroup(
            chips: [
              for (final cat in NoticeCategory.values)
                ChoiceChip(
                  label: Text(cat.label),
                  selected: _category == cat,
                  selectedColor: AppColors.secondaryContainer,
                  onSelected: (_) => setState(() => _category = cat),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Material(
            color: AppColors.surfaceContainer,
            borderRadius: BorderRadius.circular(12),
            child: SwitchListTile(
              key: const Key('notice-editor-pin'),
              title: const Text(
                '상단 고정 (중요 공지)',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
              subtitle: const Text(
                '목록 최상단과 홈 요약 배너에 우선 표시됩니다.',
                style: TextStyle(fontSize: 12),
              ),
              value: _isPinned,
              onChanged: (v) => setState(() => _isPinned = v),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: AppColors.outlineVariant),
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('notice-editor-content'),
            controller: _contentCtrl,
            maxLines: 5,
            decoration: const InputDecoration(
              labelText: '내용',
              hintText: '공지 본문을 입력해 주세요.',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Text(
                '첨부 사진 (선택)',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              const Spacer(),
              Text(
                '${_photos.length} / $_maxPhotos장',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (_photos.length < _maxPhotos)
            PhotoDropZone(
              busy: _isUploading,
              height: 120,
              onPickTap: _pickPhotos,
              onImages: _uploadMany,
            ),
          if (_photos.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: List.generate(
                _photos.length,
                (idx) => Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: AppImage(
                        source: _photos[idx],
                        width: 68,
                        height: 68,
                        fit: BoxFit.cover,
                      ),
                    ),
                    Positioned(
                      top: 2,
                      right: 2,
                      child: InkWell(
                        onTap: () => setState(() => _photos.removeAt(idx)),
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: const BoxDecoration(
                            color: Colors.black54,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.close,
                            size: 14,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(
              _error!,
              style: TextStyle(fontSize: 12, color: Colors.red.shade700),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
          child: const Text('취소'),
        ),
        FilledButton(
          onPressed: (_isSubmitting || _isUploading) ? null : _save,
          child: _isSubmitting
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(_isEditing ? '수정 저장' : '등록하기'),
        ),
      ],
    );
  }
}
