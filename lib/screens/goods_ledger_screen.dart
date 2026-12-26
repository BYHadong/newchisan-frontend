import 'dart:convert';
import 'dart:typed_data';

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
import '../widgets/goods_filter_dialog.dart';
import '../widgets/image_lightbox.dart';
import '../widgets/photo_drop_zone.dart';
import '../widgets/responsive_dialog.dart';
import '../widgets/web_dialog_helper.dart';

bool canVerifyGoodsReceipt(GoodsItem item, AppUser user) {
  if (user.role == UserRole.admin) return true;
  return item.isReceiverUser(user.id, user.name);
}

bool canManageGoods(GoodsItem item, AppUser user) {
  if (!user.isLoggedIn && user.id.isEmpty) return false;
  if (user.role == UserRole.admin) return true;
  final creator = item.createdById?.trim() ?? '';
  if (creator.isNotEmpty) return creator == user.id;
  final giver = item.giver.trim().replaceFirst(RegExp(r'^@+'), '');
  return user.name.isNotEmpty && giver == user.name;
}

class GoodsLedgerScreen extends ConsumerStatefulWidget {
  const GoodsLedgerScreen({super.key});

  @override
  ConsumerState<GoodsLedgerScreen> createState() => _GoodsLedgerScreenState();
}

class _GoodsLedgerScreenState extends ConsumerState<GoodsLedgerScreen> {
  final _searchController = TextEditingController();
  GoodsFilterOptions _filters = const GoodsFilterOptions();
  String? _selectedId;
  MentionUser? _mentionFilter;
  List<MentionUser> _mentionCandidates = const [];

  bool get _mentionOpen =>
      _mentionFilter == null &&
      _searchController.text.trimLeft().startsWith('@');

  Future<void> _loadMentionCandidates(String text) async {
    final results =
        await ref.read(membersProvider.notifier).searchMentionUsers(text);
    if (mounted) setState(() => _mentionCandidates = results);
  }

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) {
        ref.read(goodsProvider.notifier).refreshFromApi();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final goods = ref.watch(goodsProvider);
    final me = ref.watch(currentUserProvider);
    final query = _searchController.text.trim().toLowerCase();
    final filtered = goods.where((g) {
      final mention = _mentionFilter;
      if (mention != null) {
        final nick = mention.nickname;
        final giverClean = g.giver.trim().replaceFirst(RegExp(r'^@+'), '');
        if (giverClean != nick && !g.receiverNames.contains(nick)) {
          return false;
        }
      }
      final matchesStatus = switch (_filters.receiptStatus) {
        '수령 대기' => !g.isReceived,
        '수령 완료' => g.isReceived,
        _ => true,
      };
      if (!matchesStatus) return false;
      if (query.isEmpty || _mentionOpen) return true;
      return switch (_filters.searchTarget) {
        '굿즈명' => g.name.toLowerCase().contains(query),
        '전달자' => g.giver.toLowerCase().contains(query),
        '수령자' => g.receiver.toLowerCase().contains(query),
        _ => g.name.toLowerCase().contains(query) ||
            g.giver.toLowerCase().contains(query) ||
            g.receiver.toLowerCase().contains(query),
      };
    }).toList();

    final waitingCount = filtered.where((g) => !g.isReceived).length;
    final selected = filtered.isEmpty
        ? null
        : filtered.firstWhere(
            (g) => g.id == _selectedId,
            orElse: () => filtered.first,
          );
    final width = MediaQuery.sizeOf(context).width;
    final isSplit = width >= 1024;
    final isCompact = width < 768;

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: isCompact ? 16 : 52,
        vertical: isCompact ? 18 : 32,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '뉴치산 · 나눔 기록',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryStrong,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '굿즈대장',
                      style: TextStyle(
                        fontSize: isCompact ? 24 : 29,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      '전달부터 수령 인증까지 한곳에 기록해요.',
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              FilledButton.icon(
                onPressed: () => context.go('/goods/new'),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('굿즈 등록'),
              ),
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
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _searchController,
                                  onChanged: (value) {
                                    setState(() {});
                                    if (value.trimLeft().startsWith('@')) {
                                      _loadMentionCandidates(value);
                                    }
                                  },
                                  decoration: InputDecoration(
                                    hintText: '굿즈명, 전달자, 수령자로 검색 (@로 회원 검색)',
                                    prefixIcon: const Icon(Icons.search),
                                    suffixIcon: _searchController.text.isNotEmpty
                                        ? IconButton(
                                            icon: const Icon(Icons.close),
                                            onPressed: () {
                                              _searchController.clear();
                                              setState(() {});
                                            },
                                          )
                                        : null,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Badge(
                                isLabelVisible: _filters.hasActiveFilters,
                                label: Text('${_filters.activeCount}'),
                                child: IconButton.outlined(
                                  tooltip: '검색 필터',
                                  onPressed: () async {
                                    final next = await GoodsFilterDialog.show(
                                      context,
                                      initialOptions: _filters,
                                    );
                                    if (next != null && mounted) {
                                      setState(() => _filters = next);
                                    }
                                  },
                                  icon: const Icon(Icons.tune),
                                ),
                              ),
                            ],
                          ),
                          if (_mentionFilter != null) ...[
                            const SizedBox(height: 8),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: InputChip(
                                label: Text(_mentionFilter!.handle),
                                onDeleted: () =>
                                    setState(() => _mentionFilter = null),
                              ),
                            ),
                          ],
                          if (_mentionOpen) ...[
                            const SizedBox(height: 6),
                            Material(
                              color: AppColors.surfaceLowest,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                                side: const BorderSide(
                                    color: AppColors.outlineVariant),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: ConstrainedBox(
                                constraints:
                                    const BoxConstraints(maxHeight: 200),
                                child: _mentionCandidates.isEmpty
                                    ? const Padding(
                                        padding: EdgeInsets.all(14),
                                        child: Text(
                                          '일치하는 회원이 없습니다.',
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: AppColors.onSurfaceVariant,
                                          ),
                                        ),
                                      )
                                    : ListView(
                                        shrinkWrap: true,
                                        children: [
                                          for (final u in _mentionCandidates)
                                            ListTile(
                                              dense: true,
                                              title: Text(
                                                u.handle,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                  color:
                                                      AppColors.primaryStrong,
                                                ),
                                              ),
                                              onTap: () {
                                                setState(() {
                                                  _mentionFilter = u;
                                                  _searchController.clear();
                                                });
                                              },
                                            ),
                                        ],
                                      ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '굿즈 기록 ${filtered.length}건',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 9, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceContainerHigh,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '수령 대기 $waitingCount건',
                                  maxLines: 1,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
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
                                ? const Center(
                                    child: Text(
                                      '등록된 굿즈 기록이 없습니다.',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: AppColors.onSurfaceVariant,
                                      ),
                                    ),
                                  )
                                : ListView.separated(
                                    itemCount: filtered.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (context, index) {
                                final item = filtered[index];
                                final isSelected = selected?.id == item.id;
                                return InkWell(
                                  borderRadius: BorderRadius.circular(18),
                                  onTap: () {
                                    setState(() => _selectedId = item.id);
                                    if (!isSplit && !item.isReceived) {
                                      context.go('/goods/${item.id}/verify');
                                    }
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? AppColors.surfaceContainerHigh
                                          : AppColors.surfaceContainer,
                                      borderRadius: BorderRadius.circular(18),
                                      border: Border.all(
                                        color: AppColors.outlineVariant,
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                              child: AppImage(
                                                source: item.coverPhoto,
                                                width: 48,
                                                height: 48,
                                                fit: BoxFit.cover,
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    item.name,
                                                    style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      fontSize: 15,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Container(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                      horizontal: 8,
                                                      vertical: 2,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color: item.isReceived
                                                          ? AppColors
                                                              .tertiaryContainer
                                                          : AppColors
                                                              .surfaceLowest,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              6),
                                                    ),
                                                    child: Text(
                                                      item.isReceived
                                                          ? '수령 완료'
                                                          : '수령 대기',
                                                      style: TextStyle(
                                                        fontSize: 11,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color: item.isReceived
                                                            ? AppColors
                                                                .onTertiaryContainer
                                                            : AppColors
                                                                .onSurface,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            if (canManageGoods(item, me))
                                              _GoodsMenuButton(item: item)
                                            else
                                              const Icon(Icons.chevron_right,
                                                  size: 18),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          item.meetingTag,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.onSurfaceVariant,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        const Divider(height: 1),
                                        const SizedBox(height: 8),
                                        _MiniRow('전달자', item.giverHandle),
                                        _MiniRow('전달 일자', item.givenDate),
                                        _MiniRow('수령자', item.receiverHandle),
                                        _MiniRow('수령 일자', item.receivedDate),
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
                    child: _GoodsDetailCard(item: selected),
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

class _MiniRow extends StatelessWidget {
  const _MiniRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.onSurfaceVariant,
              ),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _GoodsDetailCard extends ConsumerWidget {
  const _GoodsDetailCard({required this.item});

  final GoodsItem item;

  Widget _buildPhotoTile(BuildContext context, int index) {
    final src = item.photoAssets[index].trim();
    return Semantics(
      button: src.isNotEmpty,
      label: '굿즈 사진 ${index + 1} 크게 보기',
      child: Material(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: src.isEmpty
              ? null
              : () => ImageLightbox.show(
                    context,
                    images: item.photoAssets,
                    initialIndex: index,
                  ),
          child: AspectRatio(
            aspectRatio: 4 / 3,
            child: AppImage(
              source: item.photoAssets[index],
              fit: BoxFit.contain,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUser = ref.watch(currentUserProvider);
    final canVerify = canVerifyGoodsReceipt(item, currentUser);
    final canManage = canManageGoods(item, currentUser);
    final photoViewer = item.isReceived && item.verificationPhotoAsset != null
        ? item.verificationPhotoAsset!
        : null;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceLowest,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.outlineVariant),
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.isReceived ? '수령 완료' : '수령자 · 2단계',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryStrong,
                  ),
                ),
              ),
              if (canManage) _GoodsMenuButton(item: item),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            item.name,
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          const Text(
            '전달자가 올린 사진과 내용을 확인하세요.',
            style: TextStyle(color: AppColors.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 16),
          Expanded(
            child: SingleChildScrollView(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 6,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              '전달 사진 ${item.photoAssets.length}장',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: item.isReceived
                                    ? AppColors.tertiaryContainer
                                    : AppColors.surfaceContainerHigh,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                item.isReceived ? '수령 완료' : '수령 대기',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        if (item.photoAssets.isEmpty)
                          Container(
                            height: 120,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: AppColors.surfaceContainer,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Text(
                              '등록된 사진이 없어요.',
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          )
                        else if (item.photoAssets.length == 1)
                          _buildPhotoTile(context, 0)
                        else
                          GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: item.photoAssets.length,
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: 10,
                              mainAxisSpacing: 10,
                              childAspectRatio: 4 / 3,
                            ),
                            itemBuilder: (context, index) =>
                                _buildPhotoTile(context, index),
                          ),
                        const SizedBox(height: 12),
                        Text(
                          item.description,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                        if (photoViewer != null) ...[
                          const SizedBox(height: 16),
                          const Text(
                            '수령 인증 사진',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Semantics(
                            button: true,
                            label: '수령 인증 사진 크게 보기',
                            child: Material(
                              color: AppColors.surfaceContainer,
                              borderRadius: BorderRadius.circular(14),
                              clipBehavior: Clip.antiAlias,
                              child: InkWell(
                                onTap: photoViewer.trim().isEmpty
                                    ? null
                                    : () => ImageLightbox.show(
                                          context,
                                          images: [photoViewer],
                                        ),
                                child: AspectRatio(
                                  aspectRatio: 4 / 3,
                                  child: AppImage(
                                    source: photoViewer,
                                    fit: BoxFit.contain,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    flex: 4,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceContainer,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                '전달 및 수령 내역',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 10),
                              _MiniRow('전달자', item.giverHandle),
                              _MiniRow('전달 일자', item.givenDate),
                              _MiniRow('수령자', item.receiverHandle),
                              _MiniRow('수령 일자', item.receivedDate),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        if (!item.isReceived) ...[
                          FilledButton.icon(
                            onPressed: canVerify
                                ? () => context.go('/goods/${item.id}/verify')
                                : null,
                            icon: const Icon(Icons.camera_alt_outlined,
                                size: 18),
                            label: const Text('수령 인증하기'),
                          ),
                          if (!canVerify) ...[
                            const SizedBox(height: 8),
                            const Text(
                              '지정된 수령자만 수령 확인을 할 수 있어요.',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class GoodsCreateScreen extends ConsumerStatefulWidget {
  const GoodsCreateScreen({super.key});

  @override
  ConsumerState<GoodsCreateScreen> createState() => _GoodsCreateScreenState();
}

class _GoodsCreateScreenState extends ConsumerState<GoodsCreateScreen> {
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _mentionCtrl = TextEditingController();
  final _pickerKey = GlobalKey<_ReceiverPickerState>();
  final List<String> _uploadedPhotos = [];
  List<GoodsReceiver> _receivers = const [];
  bool _isUploading = false;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _mentionCtrl.dispose();
    super.dispose();
  }

  Future<void> _uploadMany(Iterable<DroppedImage> images) async {
    final list = images.take(4 - _uploadedPhotos.length).toList();
    if (list.isEmpty) return;
    setState(() => _isUploading = true);
    final uploaded = <String>[];
    for (final img in list) {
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
        _uploadedPhotos.addAll(uploaded);
        _isUploading = false;
      });
    }
  }

  Future<void> _pickAndUploadPhotos() async {
    try {
      final picker = ImagePicker();
      final files = await picker.pickMultiImage();
      if (files.isEmpty) return;
      final items = <DroppedImage>[];
      for (final file in files.take(4 - _uploadedPhotos.length)) {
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

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 900;
    final isCompact = MediaQuery.sizeOf(context).width < 768;

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: isCompact ? 16 : 52,
        vertical: isCompact ? 18 : 32,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1040),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '전달자 · 1단계',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryStrong,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                '굿즈 등록',
                style: TextStyle(fontSize: 29, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              const Text(
                '굿즈 사진과 내용을 남기고 수령자를 지정해 주세요.',
                style: TextStyle(color: AppColors.onSurfaceVariant),
              ),
              const SizedBox(height: 22),
              Flex(
                direction: isWide ? Axis.horizontal : Axis.vertical,
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    flex: isWide ? 4 : 0,
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              '굿즈 사진',
                              style: TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceContainerHigh,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Text(
                                '사진 1장당 최대 20MB',
                                style: TextStyle(
                                    fontSize: 12, fontWeight: FontWeight.w700),
                              ),
                            ),
                            const SizedBox(height: 12),
                            PhotoDropZone(
                              busy: _isUploading,
                              height: 150,
                              onPickTap: _pickAndUploadPhotos,
                              onImages: (imgs) => _uploadMany(imgs),
                            ),
                            if (_uploadedPhotos.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: List.generate(
                                  _uploadedPhotos.length,
                                  (idx) => Stack(
                                    children: [
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(10),
                                        child: AppImage(
                                          source: _uploadedPhotos[idx],
                                          width: 72,
                                          height: 72,
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                      Positioned(
                                        top: 2,
                                        right: 2,
                                        child: InkWell(
                                          onTap: () => setState(() =>
                                              _uploadedPhotos.removeAt(idx)),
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
                          ],
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: isWide ? 24 : 0, height: isWide ? 0 : 18),
                  Flexible(
                    flex: isWide ? 6 : 0,
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text('굿즈명',
                                style: TextStyle(
                                    fontSize: 13, fontWeight: FontWeight.w700)),
                            const SizedBox(height: 6),
                            TextField(
                              controller: _nameCtrl,
                              decoration: const InputDecoration(
                                  hintText: '예: 독서 모임 나눔 도서'),
                            ),
                            const SizedBox(height: 14),
                            const Text('내용',
                                style: TextStyle(
                                    fontSize: 13, fontWeight: FontWeight.w700)),
                            const SizedBox(height: 6),
                            TextField(
                              controller: _descCtrl,
                              maxLines: 3,
                              decoration: const InputDecoration(
                                hintText:
                                    '모임에서 함께 읽은 책을 나눔해요. 사진에서 책 상태를 확인해 주세요.',
                              ),
                            ),
                            const SizedBox(height: 14),
                            const Text('수령자 태그 (@멘션)',
                                style: TextStyle(
                                    fontSize: 13, fontWeight: FontWeight.w700)),
                            const SizedBox(height: 6),
                            ReceiverPicker(
                              key: _pickerKey,
                              controller: _mentionCtrl,
                              selected: _receivers,
                              onChanged: (next) =>
                                  setState(() => _receivers = next),
                            ),
                            const SizedBox(height: 18),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                OutlinedButton(
                                  onPressed: () => context.go('/goods'),
                                  child: const Text('취소'),
                                ),
                                const SizedBox(width: 10),
                                FilledButton.icon(
                                  onPressed: (_isSubmitting || _isUploading)
                                      ? null
                                      : () async {
                                          if (_nameCtrl.text.trim().isEmpty) {
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              const SnackBar(
                                                content:
                                                    Text('굿즈명을 입력해 주세요.'),
                                              ),
                                            );
                                            return;
                                          }
                                          final pickerError =
                                              _pickerKey.currentState
                                                  ?.commitTyped();
                                          if (pickerError != null) {
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              SnackBar(
                                                  content: Text(pickerError)),
                                            );
                                            return;
                                          }
                                          if (_receivers.isEmpty) {
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              const SnackBar(
                                                content: Text(
                                                    '@목록에서 수령할 회원을 선택해 주세요.'),
                                              ),
                                            );
                                            return;
                                          }
                                          setState(() => _isSubmitting = true);
                                          try {
                                            final giver = ref
                                                .read(currentUserProvider)
                                                .name;
                                            await ref
                                                .read(goodsProvider.notifier)
                                                .createGoodsAsync(
                                                  name: _nameCtrl.text.trim(),
                                                  giver: giver.isEmpty
                                                      ? '김서윤'
                                                      : giver,
                                                  receiver: _receivers
                                                      .map((r) => r.nickname)
                                                      .join(', '),
                                                  receivers: _receivers,
                                                  description:
                                                      _descCtrl.text.trim(),
                                                  photoAssets: List<String>.from(
                                                      _uploadedPhotos),
                                                );
                                            if (context.mounted) {
                                              context.go('/goods');
                                            }
                                          } on ApiException catch (e) {
                                            if (context.mounted) {
                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(
                                                SnackBar(
                                                    content: Text(e.message)),
                                              );
                                            }
                                          } finally {
                                            if (mounted) {
                                              setState(
                                                  () => _isSubmitting = false);
                                            }
                                          }
                                        },
                                  icon: const Icon(Icons.add, size: 18),
                                  label: const Text('굿즈 등록하기'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class GoodsVerifyScreen extends ConsumerStatefulWidget {
  const GoodsVerifyScreen({super.key, required this.goodsId});

  final String goodsId;

  @override
  ConsumerState<GoodsVerifyScreen> createState() => _GoodsVerifyScreenState();
}

class _GoodsVerifyScreenState extends ConsumerState<GoodsVerifyScreen> {
  String? _verificationPhotoUrl;
  bool _isUploading = false;
  bool _isSubmitting = false;

  Future<void> _uploadVerification(Uint8List bytes, String filename) async {
    if (!mounted) return;
    setState(() => _isUploading = true);
    String? url;
    try {
      url = await ref.read(uploadRepositoryProvider).uploadImage(
            bytes: bytes,
            filename: filename,
          );
    } catch (_) {}
    final resolved = url ?? 'data:image/jpeg;base64,${base64Encode(bytes)}';
    if (mounted) {
      setState(() {
        _verificationPhotoUrl = resolved;
        _isUploading = false;
      });
    }
  }

  Future<void> _pickAndUploadPhoto() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: ImageSource.gallery);
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      await _uploadVerification(bytes, picked.name);
    } catch (_) {
      if (mounted) {
        setState(() => _isUploading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('사진을 불러오지 못했습니다.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final goods = ref.watch(goodsProvider);
    final currentUser = ref.watch(currentUserProvider);
    final found = goods.where((g) => g.id == widget.goodsId);
    final item =
        found.isNotEmpty ? found.first : (goods.isNotEmpty ? goods.first : null);
    final canVerify = item != null && canVerifyGoodsReceipt(item, currentUser);
    final isWide = MediaQuery.sizeOf(context).width >= 900;
    final isCompact = MediaQuery.sizeOf(context).width < 768;

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: isCompact ? 16 : 52,
        vertical: isCompact ? 18 : 32,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1040),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '수령자 · 3단계',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryStrong,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                '수령 인증',
                style: TextStyle(fontSize: 29, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              const Text(
                '굿즈를 받았다면 인증 사진을 올리고 수령을 완료해 주세요.',
                style: TextStyle(color: AppColors.onSurfaceVariant),
              ),
              const SizedBox(height: 22),
              if (item != null)
                Flex(
                  direction: isWide ? Axis.horizontal : Axis.vertical,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      flex: isWide ? 4 : 0,
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceContainerHigh,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: AppImage(
                                    source: item.coverPhoto,
                                    width: 56,
                                    height: 56,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.name,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w700),
                                      ),
                                      Text(
                                        '수령자 ${item.receiverHandle}',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceContainerHigh,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: const Text(
                              '수령을 완료하면 수령 일자와 인증 사진이 굿즈대장에 기록돼요.',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: isWide ? 24 : 0, height: isWide ? 0 : 18),
                    Flexible(
                      flex: isWide ? 6 : 0,
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                '인증 사진',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 10),
                              PhotoDropZone(
                                busy: _isUploading,
                                height: 160,
                                onPickTap: _pickAndUploadPhoto,
                                onImages: (imgs) => _uploadVerification(
                                    imgs.first.bytes, imgs.first.name),
                                preview: _verificationPhotoUrl == null
                                    ? null
                                    : AppImage(
                                        source: _verificationPhotoUrl!,
                                        fit: BoxFit.cover,
                                      ),
                              ),
                              const SizedBox(height: 16),
                              if (!canVerify) ...[
                                const Text(
                                  '지정된 수령자만 수령 확인을 할 수 있어요.',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppColors.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 12),
                              ],
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  FilledButton.icon(
                                    onPressed: (!canVerify ||
                                            _isSubmitting ||
                                            _isUploading)
                                        ? null
                                        : () async {
                                            setState(
                                                () => _isSubmitting = true);
                                            try {
                                              await ref
                                                  .read(goodsProvider.notifier)
                                                  .verifyReceiptAsync(
                                                    item.id,
                                                    verificationPhotoAsset:
                                                        _verificationPhotoUrl,
                                                  );
                                              if (context.mounted) {
                                                context.go(
                                                    '/goods/${item.id}/complete');
                                              }
                                            } on ApiException catch (e) {
                                              if (context.mounted) {
                                                ScaffoldMessenger.of(context)
                                                    .showSnackBar(
                                                  SnackBar(
                                                      content: Text(e.message)),
                                                );
                                              }
                                            } finally {
                                              if (mounted) {
                                                setState(() =>
                                                    _isSubmitting = false);
                                              }
                                            }
                                          },
                                    icon: const Icon(Icons.check, size: 18),
                                    label: const Text('수령 완료하기'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class GoodsCompleteScreen extends ConsumerWidget {
  const GoodsCompleteScreen({super.key, required this.goodsId});

  final String goodsId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final goods = ref.watch(goodsProvider);
    final found = goods.where((g) => g.id == goodsId);
    final item =
        found.isNotEmpty ? found.first : (goods.isNotEmpty ? goods.first : null);
    final isWide = MediaQuery.sizeOf(context).width >= 900;
    final isCompact = MediaQuery.sizeOf(context).width < 768;

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: isCompact ? 16 : 52,
        vertical: isCompact ? 18 : 32,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1040),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '굿즈대장',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryStrong,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                '수령 완료',
                style: TextStyle(fontSize: 29, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 22),
              if (item != null)
                Flex(
                  direction: isWide ? Axis.horizontal : Axis.vertical,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      flex: isWide ? 4 : 0,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceContainerHigh,
                              borderRadius: BorderRadius.circular(22),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: AppColors.tertiaryContainer,
                                        borderRadius:
                                            BorderRadius.circular(24),
                                      ),
                                      child: const Icon(
                                        Icons.check,
                                        color: AppColors.onTertiaryContainer,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 9, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: AppColors.tertiaryContainer,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Text(
                                        '수령 완료',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.onTertiaryContainer,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                const Text(
                                  '수령을 기록했어요',
                                  style: TextStyle(
                                    fontSize: 23,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                const Text(
                                  '인증 사진과 수령 일자가 굿즈대장에 저장되었어요.',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppColors.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          FilledButton(
                            onPressed: () => context.go('/goods'),
                            child: const Text('굿즈대장으로 돌아가기'),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: isWide ? 24 : 0, height: isWide ? 0 : 18),
                    Flexible(
                      flex: isWide ? 6 : 0,
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.name,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 12),
                              _MiniRow('전달자', item.giverHandle),
                              _MiniRow('전달 일자', item.givenDate),
                              _MiniRow('수령자', item.receiverHandle),
                              _MiniRow('수령 일자', item.receivedDate),
                              const SizedBox(height: 14),
                              Material(
                                color: AppColors.surfaceContainer,
                                borderRadius: BorderRadius.circular(14),
                                clipBehavior: Clip.antiAlias,
                                child: InkWell(
                                  onTap: (item.verificationPhotoAsset ??
                                              item.coverPhoto)
                                          .trim()
                                          .isEmpty
                                      ? null
                                      : () => ImageLightbox.show(
                                            context,
                                            images: [
                                              item.verificationPhotoAsset ??
                                                  item.coverPhoto,
                                            ],
                                          ),
                                  child: AspectRatio(
                                    aspectRatio: 4 / 3,
                                    child: AppImage(
                                      source: item.verificationPhotoAsset ??
                                          item.coverPhoto,
                                      fit: BoxFit.contain,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}


class _GoodsMenuButton extends ConsumerWidget {
  const _GoodsMenuButton({required this.item});

  final GoodsItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PopupMenuButton<String>(
      tooltip: '굿즈 관리',
      icon: const Icon(Icons.more_vert, size: 20),
      onSelected: (value) async {
        if (value == 'edit') {
          await showWebDialog<void>(
            context: context,
            builder: (_) => _GoodsEditDialog(item: item),
          );
        } else if (value == 'delete') {
          final ok = await showWebDialog<bool>(
            context: context,
            builder: (dialogContext) => ResponsiveAlertDialog(
              maxContentWidth: 420,
              title: const Text('굿즈 삭제'),
              content: Text("'${item.name}' 기록을 삭제할까요?"),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: const Text('취소'),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                  child: const Text('삭제'),
                ),
              ],
            ),
          );
          if (ok != true || !context.mounted) return;
          try {
            await ref.read(goodsProvider.notifier).deleteGoodsAsync(item.id);
          } on ApiException catch (e) {
            if (context.mounted) {
              ScaffoldMessenger.of(context)
                  .showSnackBar(SnackBar(content: Text(e.message)));
            }
          }
        }
      },
      itemBuilder: (_) => const [
        PopupMenuItem(value: 'edit', child: Text('수정')),
        PopupMenuItem(value: 'delete', child: Text('삭제')),
      ],
    );
  }
}

class _GoodsEditDialog extends ConsumerStatefulWidget {
  const _GoodsEditDialog({required this.item});

  final GoodsItem item;

  @override
  ConsumerState<_GoodsEditDialog> createState() => _GoodsEditDialogState();
}

class _GoodsEditDialogState extends ConsumerState<_GoodsEditDialog> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _descCtrl;
  final _mentionCtrl = TextEditingController();
  final _pickerKey = GlobalKey<_ReceiverPickerState>();
  late List<GoodsReceiver> _initialReceivers;
  late List<GoodsReceiver> _receivers;
  bool _saving = false;

  List<String> _receiverTokens(List<GoodsReceiver> list) {
    final members = ref.read(membersProvider);
    final tokens = list.map((r) {
      final id = r.id.trim();
      if (id.isNotEmpty) return 'id:$id';
      final matched = members
          .where((m) => m.name.toLowerCase() == r.nickname.trim().toLowerCase())
          .toList();
      if (matched.isNotEmpty) return 'id:${matched.first.id}';
      return 'nick:${r.nickname.trim().toLowerCase()}';
    }).toList()
      ..sort();
    return tokens;
  }

  bool get _willResetReceiptStatus {
    if (!widget.item.isReceived) return false;
    final before = _receiverTokens(_initialReceivers);
    final after = _receiverTokens(_receivers);
    if (before.length != after.length) return true;
    for (var i = 0; i < before.length; i++) {
      if (before[i] != after[i]) return true;
    }
    return false;
  }

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.item.name);
    _descCtrl = TextEditingController(text: widget.item.description);
    final members = ref.read(membersProvider);
    if (widget.item.receivers.isNotEmpty) {
      _receivers = [...widget.item.receivers];
    } else {
      final ids = widget.item.receiverUserId;
      final names = widget.item.receiverNames;
      _receivers = [
        for (var i = 0; i < names.length; i++)
          () {
            final directId = (i == 0 && ids != null && ids.isNotEmpty)
                ? ids
                : members
                    .where(
                        (m) => m.name.toLowerCase() == names[i].toLowerCase())
                    .map((m) => m.id)
                    .firstOrNull;
            return GoodsReceiver(
              id: directId ?? '',
              nickname: names[i],
            );
          }(),
      ];
    }
    _initialReceivers = [..._receivers];
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _mentionCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    void toast(String msg) =>
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    if (_nameCtrl.text.trim().isEmpty) {
      toast('굿즈명을 입력해 주세요.');
      return;
    }
    final err = _pickerKey.currentState?.commitTyped();
    if (err != null) {
      toast(err);
      return;
    }
    if (_receivers.isEmpty) {
      toast('@목록에서 수령할 회원을 선택해 주세요.');
      return;
    }
    setState(() => _saving = true);
    try {
      await ref.read(goodsProvider.notifier).updateGoodsAsync(
            widget.item.id,
            name: _nameCtrl.text.trim(),
            description: _descCtrl.text.trim(),
            receivers: _receivers,
            photoAssets: widget.item.photoAssets,
          );
      if (mounted) Navigator.of(context).pop();
    } on ApiException catch (e) {
      toast(e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ResponsiveAlertDialog(
      maxContentWidth: 500,
      title: const Text('굿즈 수정'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _nameCtrl,
            decoration: const InputDecoration(labelText: '굿즈명'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _descCtrl,
            maxLines: 3,
            decoration: const InputDecoration(labelText: '내용'),
          ),
          const SizedBox(height: 12),
          ReceiverPicker(
            key: _pickerKey,
            controller: _mentionCtrl,
            selected: _receivers,
            onChanged: (next) => setState(() => _receivers = next),
          ),
          if (_willResetReceiptStatus) ...[
            const SizedBox(height: 12),
            Container(
              key: const Key('goods-receiver-reset-banner'),
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.secondaryContainer,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.primaryStrong.withValues(alpha: 0.35),
                ),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    size: 18,
                    color: AppColors.primaryStrong,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '수령자를 변경하면 수령 상태가 "수령 대기"로 초기화됩니다.',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSecondaryContainer,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('취소'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: const Text('저장'),
        ),
      ],
    );
  }
}

/// Multi-receiver `@닉네임` picker. Hides the current user (self-tag block).
class ReceiverPicker extends ConsumerStatefulWidget {
  const ReceiverPicker({
    super.key,
    required this.controller,
    required this.selected,
    required this.onChanged,
  });

  final TextEditingController controller;
  final List<GoodsReceiver> selected;
  final ValueChanged<List<GoodsReceiver>> onChanged;

  @override
  ConsumerState<ReceiverPicker> createState() => _ReceiverPickerState();
}

class _ReceiverPickerState extends ConsumerState<ReceiverPicker> {
  static const selfTagMessage = '자기 자신은 수령자로 지정할 수 없습니다.';

  final _focus = FocusNode();
  List<MentionUser> _candidates = const [];
  bool _showPopup = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (_focus.hasFocus && mounted) {
        setState(() => _showPopup = true);
        _load(widget.controller.text);
      }
    });
    Future.microtask(() => _load(''));
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  Future<void> _load(String query) async {
    final results =
        await ref.read(membersProvider.notifier).searchMentionUsers(query);
    if (mounted) setState(() => _candidates = results);
  }

  bool _isSelf(MentionUser u) {
    final me = ref.read(currentUserProvider);
    if (me.id.isNotEmpty && u.id == me.id) return true;
    return me.name.isNotEmpty && u.nickname == me.name;
  }

  bool _isSelected(MentionUser u) => widget.selected.any((r) => r.id == u.id);

  List<MentionUser> get _visible =>
      _candidates.where((u) => !_isSelf(u) && !_isSelected(u)).toList();

  void _add(MentionUser u) {
    widget.onChanged([
      ...widget.selected,
      GoodsReceiver(id: u.id, nickname: u.nickname),
    ]);
    widget.controller.clear();
    setState(() => _showPopup = false);
    _load('');
  }

  /// Resolves typed text to a receiver. Returns an error message or null.
  String? commitTyped() {
    final typed =
        widget.controller.text.trim().replaceFirst(RegExp(r'^@+'), '').trim();
    if (typed.isEmpty) return null;
    final lower = typed.toLowerCase();
    final exactAll =
        _candidates.where((u) => u.nickname.toLowerCase() == lower).toList();
    if (exactAll.any(_isSelf)) return selfTagMessage;
    final me = ref.read(currentUserProvider);
    if (me.name.isNotEmpty && me.name.toLowerCase() == lower) {
      return selfTagMessage;
    }
    if (exactAll.isEmpty) return '@목록에서 수령할 회원을 선택해 주세요.';
    final user = exactAll.first;
    if (!_isSelected(user)) _add(user);
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visible;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.selected.isNotEmpty) ...[
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final r in widget.selected)
                InputChip(
                  label: Text(
                    r.handle,
                    style: const TextStyle(
                      color: AppColors.primaryStrong,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  backgroundColor: AppColors.secondaryContainer,
                  onDeleted: () => widget.onChanged(
                    widget.selected.where((x) => x != r).toList(),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
        ],
        TextField(
          controller: widget.controller,
          focusNode: _focus,
          onTap: () {
            setState(() => _showPopup = true);
            _load(widget.controller.text);
          },
          onChanged: (value) {
            setState(() => _showPopup = true);
            _load(value);
          },
          decoration: const InputDecoration(
            prefixIcon: Icon(
              Icons.alternate_email,
              size: 18,
              color: AppColors.primaryStrong,
            ),
            hintText: '@를 입력해 수령할 회원을 태그하세요 (여러 명 가능)',
          ),
        ),
        if (_showPopup) ...[
          const SizedBox(height: 6),
          Material(
            color: AppColors.surfaceLowest,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(color: AppColors.outlineVariant),
            ),
            clipBehavior: Clip.antiAlias,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 220),
              child: visible.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(14),
                      child: Text(
                        '일치하는 회원이 없습니다.',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      itemCount: visible.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, idx) {
                        final u = visible[idx];
                        return ListTile(
                          dense: true,
                          leading: CircleAvatar(
                            radius: 15,
                            backgroundColor: AppColors.secondaryContainer,
                            child: Text(
                              u.nickname.isNotEmpty ? u.nickname[0] : '@',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.onSecondaryContainer,
                              ),
                            ),
                          ),
                          title: Text(
                            u.handle,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.primaryStrong,
                            ),
                          ),
                          trailing: Text(
                            u.role.label,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                          onTap: () => _add(u),
                        );
                      },
                    ),
            ),
          ),
        ],
      ],
    );
  }
}
