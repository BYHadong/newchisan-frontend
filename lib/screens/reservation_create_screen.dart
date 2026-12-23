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

class ReservationCreateScreen extends ConsumerStatefulWidget {
  const ReservationCreateScreen({
    super.key,
    this.editId,
    this.initialDate,
  });

  final String? editId;
  final String? initialDate;

  @override
  ConsumerState<ReservationCreateScreen> createState() =>
      _ReservationCreateScreenState();
}

class _ReservationCreateScreenState
    extends ConsumerState<ReservationCreateScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _noticeController = TextEditingController();
  DateTime _selectedDate =
      ApiConfig.requireAuthOnStart ? DateTime.now() : DateTime(2026, 11, 14);
  TimeOfDay _startTime = const TimeOfDay(hour: 14, minute: 0);
  TimeOfDay _endTime = const TimeOfDay(hour: 16, minute: 0);
  String _selectedAsset = kEventPhotoPresets.first.asset;
  bool _initialized = false;
  bool _isUploading = false;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _noticeController.dispose();
    super.dispose();
  }

  void _initFromArgs() {
    if (_initialized) return;
    _initialized = true;

    if (widget.initialDate != null) {
      final parsed = DateTime.tryParse(widget.initialDate!);
      if (parsed != null) _selectedDate = parsed;
    }

    if (widget.editId != null) {
      final list = ref.read(reservationsProvider);
      final found = list.where((r) => r.id == widget.editId);
      if (found.isNotEmpty) {
        final r = found.first;
        _titleController.text = r.title;
        _descController.text = r.description;
        _noticeController.text = r.notice;
        _selectedDate = r.startDate;
        _selectedAsset = r.imageAsset;
      }
    }
  }

  String _formatTime(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  Future<void> _pickAndUploadPhoto() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: ImageSource.gallery);
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      setState(() => _isUploading = true);
      String? url;
      try {
        url = await ref.read(uploadRepositoryProvider).uploadImage(
              bytes: bytes,
              filename: picked.name,
            );
      } catch (_) {}
      final resolved = url ?? 'data:image/jpeg;base64,${base64Encode(bytes)}';
      if (mounted) {
        setState(() {
          _selectedAsset = resolved;
          _isUploading = false;
        });
      }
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
    _initFromArgs();
    final role = ref.watch(roleProvider);
    final isWide = MediaQuery.sizeOf(context).width >= 1024;
    final isCompact = MediaQuery.sizeOf(context).width < 768;

    if (role == UserRole.general) {
      return Center(
        child: Card(
          margin: const EdgeInsets.all(24),
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.lock_outline,
                    size: 40, color: AppColors.primaryStrong),
                const SizedBox(height: 12),
                const Text(
                  '멤버십 전용 기능입니다',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                const Text(
                  '파티룸 예약 방은 멤버십 회원만 생성할 수 있습니다.\n기존 예약 방에 참가하거나 운영자에게 멤버십 승급을 요청해 주세요.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.onSurfaceVariant),
                ),
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: () => context.go('/'),
                  child: const Text('다가오는 일정으로 돌아가기'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final dateText =
        '${_selectedDate.year}년 ${_selectedDate.month}월 ${_selectedDate.day}일';

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: isCompact ? 16 : 52,
        vertical: isCompact ? 18 : 32,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextButton.icon(
                onPressed: () => context.go('/'),
                icon: const Icon(Icons.chevron_left, size: 18),
                label: const Text('캘린더로 돌아가기'),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primaryStrong,
                  padding: EdgeInsets.zero,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'NEW RESERVATION',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1,
                  color: AppColors.primaryStrong,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                widget.editId != null ? '예약 수정하기' : '새 예약 만들기',
                style: TextStyle(
                  fontSize: isCompact ? 26 : 32,
                  fontWeight: FontWeight.w700,
                  color: AppColors.onSurface,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                '모임의 날짜와 시간을 정하고 참가자에게 필요한 정보를 알려주세요.',
                style: TextStyle(color: AppColors.onSurfaceVariant),
              ),
              const SizedBox(height: 22),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 7,
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Text(
                                '모임 제목',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 6),
                              TextFormField(
                                controller: _titleController,
                                decoration: const InputDecoration(
                                  hintText: '예: 가을 독서 모임',
                                ),
                                validator: (v) =>
                                    (v == null || v.trim().isEmpty)
                                        ? '제목을 입력해 주세요.'
                                        : null,
                              ),
                              const SizedBox(height: 16),
                              const Text(
                                '한 줄 소개',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 6),
                              TextFormField(
                                controller: _descController,
                                decoration: const InputDecoration(
                                  hintText: '예: 함께 읽은 책에 대해 편하게 이야기해요.',
                                  helperText: '예약 목록에 표시돼요.',
                                ),
                              ),
                              const SizedBox(height: 16),
                              Row(
                                children: [
                                  const Text(
                                    '대표 사진 (선택)',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    '1 / 1장',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              SizedBox(
                                height: 72,
                                child: ListView.separated(
                                  scrollDirection: Axis.horizontal,
                                  itemCount: kEventPhotoPresets.length + 1,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(width: 8),
                                  itemBuilder: (context, idx) {
                                    if (idx == 0) {
                                      final isCustom = !kEventPhotoPresets.any(
                                        (p) => p.asset == _selectedAsset,
                                      );
                                      return InkWell(
                                        onTap: _isUploading
                                            ? null
                                            : _pickAndUploadPhoto,
                                        borderRadius: BorderRadius.circular(12),
                                        child: Container(
                                          width: 88,
                                          decoration: BoxDecoration(
                                            color: AppColors.surfaceContainer,
                                            borderRadius:
                                                BorderRadius.circular(12),
                                            border: Border.all(
                                              color: isCustom
                                                  ? AppColors.primaryStrong
                                                  : AppColors.outlineVariant,
                                              width: isCustom ? 2.5 : 1,
                                            ),
                                          ),
                                          child: _isUploading
                                              ? const Center(
                                                  child: SizedBox(
                                                    width: 22,
                                                    height: 22,
                                                    child:
                                                        CircularProgressIndicator(
                                                      strokeWidth: 2,
                                                    ),
                                                  ),
                                                )
                                              : isCustom
                                                  ? ClipRRect(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              10),
                                                      child: AppImage(
                                                        source: _selectedAsset,
                                                        fit: BoxFit.cover,
                                                      ),
                                                    )
                                                  : const Column(
                                                      mainAxisAlignment:
                                                          MainAxisAlignment
                                                              .center,
                                                      children: [
                                                        Icon(
                                                          Icons
                                                              .add_photo_alternate_outlined,
                                                          size: 22,
                                                          color: AppColors
                                                              .primaryStrong,
                                                        ),
                                                        SizedBox(height: 4),
                                                        Text(
                                                          '사진 업로드',
                                                          style: TextStyle(
                                                            fontSize: 11,
                                                            fontWeight:
                                                                FontWeight.w700,
                                                            color: AppColors
                                                                .primaryStrong,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                        ),
                                      );
                                    }
                                    final preset = kEventPhotoPresets[idx - 1];
                                    final selected =
                                        _selectedAsset == preset.asset;
                                    return InkWell(
                                      onTap: () => setState(
                                          () => _selectedAsset = preset.asset),
                                      borderRadius: BorderRadius.circular(12),
                                      child: Container(
                                        width: 88,
                                        decoration: BoxDecoration(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          border: Border.all(
                                            color: selected
                                                ? AppColors.primaryStrong
                                                : AppColors.outlineVariant,
                                            width: selected ? 2.5 : 1,
                                          ),
                                        ),
                                        child: ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                          child: AppImage(
                                            source: preset.asset,
                                            fit: BoxFit.cover,
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                              const SizedBox(height: 16),
                              Wrap(
                                spacing: 12,
                                runSpacing: 12,
                                children: [
                                  SizedBox(
                                    width: isCompact ? double.infinity : 200,
                                    child: _PickerField(
                                      label: '날짜',
                                      icon: Icons.calendar_today_outlined,
                                      value: dateText,
                                      onTap: () async {
                                        final picked = await showDatePicker(
                                          context: context,
                                          initialDate: _selectedDate,
                                          firstDate: DateTime(2026, 1, 1),
                                          lastDate: DateTime(2027, 12, 31),
                                        );
                                        if (picked != null) {
                                          setState(() => _selectedDate = picked);
                                        }
                                      },
                                    ),
                                  ),
                                  SizedBox(
                                    width: isCompact ? 150 : 160,
                                    child: _PickerField(
                                      label: '시작 시간',
                                      icon: Icons.schedule,
                                      value: _formatTime(_startTime),
                                      onTap: () async {
                                        final picked = await showTimePicker(
                                          context: context,
                                          initialTime: _startTime,
                                        );
                                        if (picked != null) {
                                          setState(() => _startTime = picked);
                                        }
                                      },
                                    ),
                                  ),
                                  SizedBox(
                                    width: isCompact ? 150 : 160,
                                    child: _PickerField(
                                      label: '종료 시간',
                                      icon: Icons.schedule,
                                      value: _formatTime(_endTime),
                                      onTap: () async {
                                        final picked = await showTimePicker(
                                          context: context,
                                          initialTime: _endTime,
                                        );
                                        if (picked != null) {
                                          setState(() => _endTime = picked);
                                        }
                                      },
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              const Text(
                                '안내 문구',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 6),
                              TextFormField(
                                controller: _noticeController,
                                maxLines: 3,
                                decoration: const InputDecoration(
                                  hintText: '모임 장소, 준비물, 진행 방식 등을 적어주세요.',
                                ),
                              ),
                              const SizedBox(height: 22),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  OutlinedButton(
                                    onPressed: () => context.go('/'),
                                    child: const Text('취소'),
                                  ),
                                  const SizedBox(width: 10),
                                  FilledButton(
                                    onPressed: (_isSubmitting || _isUploading)
                                        ? null
                                        : () async {
                                            if (!_formKey.currentState!
                                                .validate()) {
                                              return;
                                            }
                                            final startAt = DateTime(
                                              _selectedDate.year,
                                              _selectedDate.month,
                                              _selectedDate.day,
                                              _startTime.hour,
                                              _startTime.minute,
                                            );
                                            final endAt = DateTime(
                                              _selectedDate.year,
                                              _selectedDate.month,
                                              _selectedDate.day,
                                              _endTime.hour,
                                              _endTime.minute,
                                            );
                                            final desc = _descController.text
                                                    .trim()
                                                    .isEmpty
                                                ? '함께 즐거운 시간 보내요.'
                                                : _descController.text.trim();
                                            final notice = _noticeController
                                                    .text
                                                    .trim()
                                                    .isEmpty
                                                ? '모임 시작 10분 전부터 입장할 수 있어요.'
                                                : _noticeController.text.trim();

                                            setState(
                                                () => _isSubmitting = true);
                                            try {
                                              if (widget.editId != null) {
                                                await ref
                                                    .read(reservationsProvider
                                                        .notifier)
                                                    .updateReservationAsync(
                                                      id: widget.editId!,
                                                      startDate: startAt,
                                                      endDate: endAt,
                                                      title: _titleController
                                                          .text
                                                          .trim(),
                                                      description: desc,
                                                      notice: notice,
                                                      imageAsset:
                                                          _selectedAsset,
                                                    );
                                              } else {
                                                final newId = await ref
                                                    .read(reservationsProvider
                                                        .notifier)
                                                    .createReservationAsync(
                                                      startDate: startAt,
                                                      endDate: endAt,
                                                      title: _titleController
                                                          .text
                                                          .trim(),
                                                      description: desc,
                                                      notice: notice,
                                                      imageAsset:
                                                          _selectedAsset,
                                                      maxParticipants: 10,
                                                      hostName: ref
                                                          .read(
                                                              currentUserProvider)
                                                          .name,
                                                    );
                                                ref
                                                    .read(
                                                        selectedReservationIdProvider
                                                            .notifier)
                                                    .select(newId);
                                              }
                                              if (context.mounted) {
                                                context.go('/');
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
                                    child: _isSubmitting
                                        ? const SizedBox(
                                            width: 18,
                                            height: 18,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                            ),
                                          )
                                        : Text(widget.editId != null
                                            ? '수정 저장'
                                            : '예약 만들기'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (isWide) ...[
                    const SizedBox(width: 24),
                    SizedBox(
                      width: 280,
                      child: Container(
                        padding: const EdgeInsets.all(22),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainerHigh,
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 9, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppColors.secondaryContainer,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                '멤버십 전용',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.onSecondaryContainer,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              '어떤 모임을 열어볼까요?',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              '예약을 만들면 캘린더에 공개돼요. 게스트 링크로 회원이 아닌 친구도 초대할 수 있어요.',
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.onSurfaceVariant,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PickerField extends StatelessWidget {
  const _PickerField({
    required this.label,
    required this.icon,
    required this.value,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainer,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.outline),
            ),
            child: Row(
              children: [
                Icon(icon, size: 17, color: AppColors.onSurfaceVariant),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    value,
                    style: const TextStyle(fontSize: 14),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
