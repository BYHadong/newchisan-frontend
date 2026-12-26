import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../core/api_client.dart';
import '../core/server_time.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/app_image.dart';
import '../widgets/image_lightbox.dart';
import '../widgets/photo_drop_zone.dart';
import '../widgets/themed_pickers.dart';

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
  DateTime _serverNow = ServerClock.now();
  DateTime _selectedDate = dateOnly(ServerClock.now());
  TimeOfDay _startTime = const TimeOfDay(hour: 14, minute: 0);
  TimeOfDay _endTime = const TimeOfDay(hour: 16, minute: 0);
  bool _userModifiedSchedule = false;
  String _selectedAsset = '';
  bool _isRecruitmentClosed = false;
  bool _initialized = false;
  bool _loadingEdit = false;
  bool _isUploading = false;
  bool _isSubmitting = false;

  void _applyDefaultsFromClock(DateTime now) {
    final defaults = computeDefaultScheduleSlots(now, allowNextDayEnd: true);
    DateTime resolvedDate = defaults.date;
    if (widget.initialDate != null && widget.initialDate!.trim().isNotEmpty) {
      final parsed = DateTime.tryParse(widget.initialDate!.trim());
      if (parsed != null) {
        final d = dateOnly(parsed);
        if (!d.isBefore(defaults.date)) {
          resolvedDate = d;
        }
      }
    }
    _selectedDate = resolvedDate;
    _startTime = defaults.startTime;
    _endTime = defaults.endTime;
  }

  @override
  void initState() {
    super.initState();
    _initFromArgs();
    Future.microtask(() async {
      final fetched = await ref.read(serverTimeFetcherProvider)();
      if (!mounted) return;
      setState(() {
        _serverNow = fetched;
        if (widget.editId == null && !_userModifiedSchedule) {
          _applyDefaultsFromClock(fetched);
        }
      });
    });
    if (widget.editId != null) {
      final list = ref.read(reservationsProvider);
      if (list.where((r) => r.id == widget.editId).isEmpty) {
        _loadingEdit = true;
        Future.microtask(() async {
          try {
            final detail = await ref
                .read(reservationRepositoryProvider)
                .fetchDetail(widget.editId!);
            if (detail != null && mounted) {
              setState(() {
                _applyReservation(detail);
                _loadingEdit = false;
              });
              return;
            }
          } catch (_) {}
          if (mounted) setState(() => _loadingEdit = false);
        });
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _noticeController.dispose();
    super.dispose();
  }

  void _applyReservation(Reservation r) {
    _titleController.text = r.title;
    _descController.text = r.description;
    _noticeController.text = r.notice;
    _selectedAsset = r.imageAsset;
    _isRecruitmentClosed = r.isRecruitmentClosed;
    final s = r.startDate.toLocal();
    final e = (r.endDate ?? r.startDate.add(const Duration(hours: 2))).toLocal();
    _selectedDate = DateTime(s.year, s.month, s.day);
    _startTime = TimeOfDay.fromDateTime(s);
    _endTime = TimeOfDay.fromDateTime(e);
  }

  void _initFromArgs() {
    if (_initialized) return;
    _initialized = true;

    if (widget.editId != null) {
      final list = ref.read(reservationsProvider);
      final found = list.where((r) => r.id == widget.editId);
      if (found.isNotEmpty) {
        _applyReservation(found.first);
      }
    } else {
      _applyDefaultsFromClock(_serverNow);
    }
  }

  Future<void> _uploadBytes(Uint8List bytes, String filename) async {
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
        _selectedAsset = resolved;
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
      await _uploadBytes(bytes, picked.name);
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
              if (_loadingEdit) ...[
                const LinearProgressIndicator(),
                const SizedBox(height: 12),
              ],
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
                                    _selectedAsset.isEmpty ? '0 / 1장' : '1 / 1장',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              PhotoDropZone(
                                busy: _isUploading,
                                height: 150,
                                onPickTap: _pickAndUploadPhoto,
                                onImages: (imgs) => _uploadBytes(
                                    imgs.first.bytes, imgs.first.name),
                                preview: _selectedAsset.isEmpty
                                    ? null
                                    : Stack(
                                        fit: StackFit.expand,
                                        children: [
                                          GestureDetector(
                                            onTap: _selectedAsset.trim().isEmpty
                                                ? null
                                                : () => ImageLightbox.show(
                                                      context,
                                                      images: [_selectedAsset],
                                                    ),
                                            child: AppImage(
                                              source: _selectedAsset,
                                              fit: BoxFit.cover,
                                            ),
                                          ),
                                          Positioned(
                                            top: 6,
                                            right: 6,
                                            child: IconButton.filledTonal(
                                              tooltip: '사진 삭제',
                                              icon: const Icon(Icons.close,
                                                  size: 16),
                                              onPressed: () => setState(
                                                  () => _selectedAsset = ''),
                                            ),
                                          ),
                                        ],
                                      ),
                              ),
                              const SizedBox(height: 16),
                              Builder(
                                builder: (context) {
                                  final startMins =
                                      _startTime.hour * 60 + _startTime.minute;
                                  final endMins =
                                      _endTime.hour * 60 + _endTime.minute;
                                  final isSameTime = startMins == endMins;
                                  final crossesMidnight = endMins < startMins;
                                  final startAt = DateTime(
                                    _selectedDate.year,
                                    _selectedDate.month,
                                    _selectedDate.day,
                                    _startTime.hour,
                                    _startTime.minute,
                                  );
                                  final endDay = crossesMidnight
                                      ? _selectedDate
                                          .add(const Duration(days: 1))
                                      : _selectedDate;
                                  final endAt = DateTime(
                                    endDay.year,
                                    endDay.month,
                                    endDay.day,
                                    _endTime.hour,
                                    _endTime.minute,
                                  );
                                  final durationText = formatDurationKo(
                                    endAt.difference(startAt),
                                  );
                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Wrap(
                                        spacing: 12,
                                        runSpacing: 12,
                                        children: [
                                          SizedBox(
                                            width: isCompact
                                                ? double.infinity
                                                : 200,
                                            child: ThemedDateField(
                                              label: '날짜',
                                              value: _selectedDate,
                                              firstDate: dateOnly(_serverNow),
                                              lastDate: DateTime(
                                                _serverNow.year + 3,
                                                12,
                                                31,
                                              ),
                                              onChanged: (picked) => setState(
                                                () {
                                                  _userModifiedSchedule = true;
                                                  _selectedDate = picked;
                                                },
                                              ),
                                            ),
                                          ),
                                          SizedBox(
                                            width: isCompact ? 150 : 160,
                                            child: ThemedTimeField(
                                              label: '시작 시간',
                                              value: _startTime,
                                              onChanged: (picked) => setState(
                                                () {
                                                  _userModifiedSchedule = true;
                                                  _startTime = picked;
                                                },
                                              ),
                                            ),
                                          ),
                                          SizedBox(
                                            width: isCompact ? 150 : 160,
                                            child: ThemedTimeField(
                                              label: '종료 시간',
                                              value: _endTime,
                                              onChanged: (picked) => setState(
                                                () {
                                                  _userModifiedSchedule = true;
                                                  _endTime = picked;
                                                },
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        isSameTime
                                            ? '종료 시간은 시작 시간과 달라야 합니다.'
                                            : crossesMidnight
                                                ? '익일 종료 · 총 $durationText'
                                                : '총 $durationText',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: isSameTime
                                              ? Colors.red.shade700
                                              : crossesMidnight
                                                  ? AppColors.primaryStrong
                                                  : AppColors.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  );
                                },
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
                              if (widget.editId != null) ...[
                                const SizedBox(height: 16),
                                Material(
                                  color: _isRecruitmentClosed
                                      ? AppColors.recruitmentClosedSoftBg
                                      : AppColors.surfaceContainer,
                                  borderRadius: BorderRadius.circular(12),
                                  child: SwitchListTile(
                                    secondary: Icon(
                                      _isRecruitmentClosed
                                          ? Icons.lock
                                          : Icons.lock_open_outlined,
                                      color: _isRecruitmentClosed
                                          ? AppColors.recruitmentClosedFill
                                          : AppColors.onSurfaceVariant,
                                    ),
                                    activeTrackColor:
                                        AppColors.recruitmentClosedFill,
                                    title: Text(
                                      '모집 마감',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: _isRecruitmentClosed
                                            ? AppColors.recruitmentClosedText
                                            : AppColors.onSurface,
                                      ),
                                    ),
                                    subtitle: const Text(
                                      '켜면 신규 참가 신청을 받지 않아요. (기존 참가자 취소는 가능)',
                                      style: TextStyle(fontSize: 12),
                                    ),
                                    value: _isRecruitmentClosed,
                                    onChanged: (v) => setState(
                                      () => _isRecruitmentClosed = v,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      side: BorderSide(
                                        color: _isRecruitmentClosed
                                            ? AppColors.recruitmentClosedBorder
                                            : AppColors.outlineVariant,
                                        width: _isRecruitmentClosed ? 1.5 : 1,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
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
                                            final startMins =
                                                _startTime.hour * 60 +
                                                    _startTime.minute;
                                            final endMins = _endTime.hour * 60 +
                                                _endTime.minute;
                                            if (startMins == endMins) {
                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(
                                                const SnackBar(
                                                  content: Text(
                                                    '종료 시간은 시작 시간과 달라야 합니다.',
                                                  ),
                                                ),
                                              );
                                              return;
                                            }
                                            final startAt = DateTime(
                                              _selectedDate.year,
                                              _selectedDate.month,
                                              _selectedDate.day,
                                              _startTime.hour,
                                              _startTime.minute,
                                            );
                                            if (widget.editId == null &&
                                                isPastDateTimeMinute(
                                                  startAt,
                                                  _serverNow,
                                                )) {
                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(
                                                const SnackBar(
                                                  content: Text(
                                                    '현재 시각 이전 시간으로는 예약을 생성할 수 없습니다.',
                                                  ),
                                                ),
                                              );
                                              return;
                                            }
                                            final endDay = endMins < startMins
                                                ? _selectedDate.add(
                                                    const Duration(days: 1),
                                                  )
                                                : _selectedDate;
                                            final endAt = DateTime(
                                              endDay.year,
                                              endDay.month,
                                              endDay.day,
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
                                                      isRecruitmentClosed:
                                                          _isRecruitmentClosed,
                                                    );
                                              } else {
                                                final currentUser = ref.read(
                                                  currentUserProvider,
                                                );
                                                final resolvedHost =
                                                    currentUser.name
                                                            .trim()
                                                            .isNotEmpty
                                                        ? currentUser.name
                                                            .trim()
                                                        : '호스트';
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
                                                      hostName: resolvedHost,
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
