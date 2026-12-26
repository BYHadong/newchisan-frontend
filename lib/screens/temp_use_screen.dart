import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:table_calendar/table_calendar.dart';
import '../core/api_client.dart';
import '../core/server_time.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/responsive_dialog.dart';
import '../widgets/temp_use_filter_dialog.dart';
import '../widgets/themed_pickers.dart';
import '../widgets/web_dialog_helper.dart';

bool canManageTempUse(TempUseItem item, AppUser currentUser, UserRole role) {
  if (role == UserRole.admin || currentUser.role == UserRole.admin) {
    return true;
  }
  final creatorId = item.createdById?.trim() ?? '';
  if (creatorId.isNotEmpty) {
    return currentUser.id.isNotEmpty && creatorId == currentUser.id;
  }
  return currentUser.name.trim().isNotEmpty &&
      item.requester.trim() == currentUser.name.trim();
}

(Color, Color) _tempUseStatusColors(TempUseStatus status) {
  return switch (status) {
    TempUseStatus.upcoming => (
        AppColors.tertiaryContainer,
        AppColors.onTertiaryContainer,
      ),
    TempUseStatus.inProgress => (
        AppColors.secondaryContainer,
        AppColors.onSecondaryContainer,
      ),
    TempUseStatus.completed => (
        AppColors.surfaceContainerHigh,
        AppColors.onSurfaceVariant,
      ),
  };
}

Future<bool> _confirmDeleteTempUse(
  BuildContext context,
  TempUseItem item,
) async {
  final result = await showWebDialog<bool>(
    context: context,
    builder: (ctx) => ResponsiveAlertDialog(
      maxContentWidth: 420,
      title: const Text('임시 사용 삭제'),
      content: Text("'${item.purpose}' 임시 사용 기록을 삭제할까요?"),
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

class TempUseListScreen extends ConsumerStatefulWidget {
  const TempUseListScreen({super.key});

  @override
  ConsumerState<TempUseListScreen> createState() => _TempUseListScreenState();
}

class _TempUseListScreenState extends ConsumerState<TempUseListScreen> {
  bool _showCalendar = false;
  TempUseFilterOptions _filter = const TempUseFilterOptions();
  late DateTime _selectedDay;
  late DateTime _focusedDay;
  DateTime _serverNow = ServerClock.now();

  @override
  void initState() {
    super.initState();
    final initial = ApiConfig.requireAuthOnStart
        ? _serverNow
        : DateTime(2026, 11, 20);
    _selectedDay = DateTime(initial.year, initial.month, initial.day);
    _focusedDay = _selectedDay;
    Future.microtask(() async {
      final fetched = await ref.read(serverTimeFetcherProvider)();
      if (mounted) {
        setState(() => _serverNow = fetched);
        ref.read(tempUsesProvider.notifier).refreshFromApi();
      }
    });
  }

  static String _isoDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _pickCalendarDate(DateTime currentFocused) async {
    final picked = await ThemedDateField.showPickerDialog(
      context,
      initialDate: _selectedDay,
      firstDate: DateTime(2025, 1, 1),
      lastDate: DateTime(2028, 12, 31),
    );
    if (picked != null && mounted) {
      setState(() {
        _selectedDay = DateTime(picked.year, picked.month, picked.day);
        _focusedDay = _selectedDay;
      });
    }
  }

  Future<void> _handleDelete(TempUseItem item) async {
    final confirmed = await _confirmDeleteTempUse(context, item);
    if (!confirmed || !mounted) return;
    try {
      await ref.read(tempUsesProvider.notifier).deleteTempUseAsync(item.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('임시 사용 기록을 삭제했어요.')),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = ref.watch(tempUsesProvider);
    final currentUser = ref.watch(currentUserProvider);
    final role = ref.watch(roleProvider);
    final now = DateTime.now();
    final filteredItems = _filter.apply(
      items,
      userId: currentUser.id,
      userName: currentUser.name,
      now: now,
    );
    final upcomingCount = filteredItems
        .where((e) => e.effectiveStatusAt(now) == TempUseStatus.upcoming)
        .length;
    final inProgressCount = filteredItems
        .where((e) => e.effectiveStatusAt(now) == TempUseStatus.inProgress)
        .length;
    final visibleItems = _showCalendar
        ? filteredItems.where((t) => isSameDay(t.date, _selectedDay)).toList()
        : filteredItems;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isCompact = screenWidth < 768;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        isCompact ? 16 : 52,
        isCompact ? 18 : 32,
        isCompact ? 16 : 52,
        isCompact ? 32 : 36,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '파티룸 · 임시 사용',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryStrong,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          '임시 사용',
                          style: TextStyle(
                            fontSize: isCompact ? 26 : 29,
                            fontWeight: FontWeight.w700,
                            color: AppColors.onSurface,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          '파티룸을 잠시 사용하는 일정을 한눈에 확인해요.',
                          style: TextStyle(
                            fontSize: 14,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: () => context.go('/temp-use/new'),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('임시 사용 등록'),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(isCompact ? 12 : 24),
                decoration: BoxDecoration(
                  color: AppColors.surfaceLowest,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppColors.outlineVariant),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final filterButton = Badge(
                            isLabelVisible: _filter.hasActiveFilters,
                            label: Text('${_filter.activeCount}'),
                            child: IconButton.outlined(
                              tooltip: '임시 사용 필터',
                              onPressed: () async {
                                final next = await TempUseFilterDialog.show(
                                  context,
                                  initialOptions: _filter,
                                );
                                if (next != null && mounted) {
                                  setState(() => _filter = next);
                                }
                              },
                              icon: const Icon(Icons.tune, size: 18),
                            ),
                          );
                          final viewModeToggle = ViewModeToggle(
                            isCalendar: _showCalendar,
                            listLabel: '목록순',
                            calendarLabel: '캘린더',
                            onChanged: (next) =>
                                setState(() => _showCalendar = next),
                          );
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              ConstrainedBox(
                                constraints: BoxConstraints(
                                  maxWidth: constraints.maxWidth * 0.52,
                                ),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        '임시 사용 ${filteredItems.length}건',
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.onSurface,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 9,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.tertiaryContainer,
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          '예정 $upcomingCount건',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color:
                                                AppColors.onTertiaryContainer,
                                          ),
                                        ),
                                      ),
                                      if (inProgressCount > 0) ...[
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 9,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.secondaryContainer,
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            '사용 중 $inProgressCount건',
                                            style: const TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors
                                                  .onSecondaryContainer,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Align(
                                  alignment: Alignment.centerRight,
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerRight,
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        filterButton,
                                        const SizedBox(width: 8),
                                        viewModeToggle,
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Divider(height: 1),
                    if (_showCalendar) ...[
                      const SizedBox(height: 8),
                      TableCalendar<TempUseItem>(
                        locale: AppCalendarConfig.locale,
                        firstDay: DateTime.utc(2025, 1, 1),
                        lastDay: DateTime.utc(2028, 12, 31),
                        focusedDay: _focusedDay,
                        availableGestures: AvailableGestures.horizontalSwipe,
                        rowHeight:
                            AppCalendarConfig.rowHeightForWidth(screenWidth),
                        daysOfWeekHeight:
                            AppCalendarConfig.daysOfWeekHeightForWidth(
                          screenWidth,
                        ),
                        calendarStyle: AppCalendarConfig.buildCalendarStyle(),
                        selectedDayPredicate: (day) =>
                            isSameDay(_selectedDay, day),
                        eventLoader: (day) => filteredItems
                            .where((t) => isSameDay(t.date, day))
                            .toList(),
                        headerStyle: const HeaderStyle(
                          formatButtonVisible: false,
                          titleCentered: true,
                          leftChevronMargin: EdgeInsets.zero,
                          rightChevronMargin: EdgeInsets.zero,
                          leftChevronPadding: EdgeInsets.all(8),
                          rightChevronPadding: EdgeInsets.all(8),
                          titleTextFormatter: AppCalendarConfig.formatYearMonth,
                        ),
                        daysOfWeekStyle: const DaysOfWeekStyle(
                          dowTextFormatter: AppCalendarConfig.weekdayText,
                        ),
                        onHeaderTapped: _pickCalendarDate,
                        calendarBuilders: CalendarBuilders(
                          headerTitleBuilder: (ctx, day) =>
                              AppCalendarConfig.buildClickableHeaderTitle(
                            ctx,
                            day,
                            onTap: () => _pickCalendarDate(day),
                          ),
                        ),
                        onDaySelected: (selectedDay, focusedDay) {
                          setState(() {
                            _selectedDay = DateTime(
                              selectedDay.year,
                              selectedDay.month,
                              selectedDay.day,
                            );
                            _focusedDay = focusedDay;
                          });
                        },
                        onPageChanged: (focusedDay) {
                          setState(() => _focusedDay = focusedDay);
                        },
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainer,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.outlineVariant),
                        ),
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              '${_selectedDay.month}월 ${_selectedDay.day}일 (${AppCalendarConfig.weekdayText(_selectedDay)}) 임시 사용 ${visibleItems.length}건',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.onSurface,
                              ),
                            ),
                            if (!isPastCalendarDate(_selectedDay, _serverNow))
                              FilledButton.tonalIcon(
                                onPressed: () => context.go(
                                  '/temp-use/new?date=${_isoDate(_selectedDay)}',
                                ),
                                icon: const Icon(Icons.add, size: 16),
                                label: const Text('이 날짜로 등록'),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    if (visibleItems.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 32),
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _filter.hasActiveFilters
                                    ? '조건에 맞는 임시 사용 내역이 없습니다.'
                                    : (_showCalendar
                                        ? '선택한 날짜에 등록된 임시 사용이 없습니다.'
                                        : '등록된 임시 사용 내역이 없습니다.'),
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: AppColors.onSurfaceVariant,
                                ),
                              ),
                              if (_filter.hasActiveFilters) ...[
                                const SizedBox(height: 10),
                                OutlinedButton.icon(
                                  onPressed: () => setState(
                                    () => _filter =
                                        const TempUseFilterOptions(),
                                  ),
                                  icon: const Icon(Icons.restart_alt, size: 16),
                                  label: const Text('필터 초기화'),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ...List.generate(visibleItems.length, (idx) {
                      final item = visibleItems[idx];
                      final canManage =
                          canManageTempUse(item, currentUser, role);
                      final status = item.effectiveStatusAt(now);
                      final (badgeBg, badgeFg) = _tempUseStatusColors(status);
                      return Column(
                        children: [
                          InkWell(
                            onTap: () =>
                                context.go('/temp-use/${item.id}/complete'),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.displayDateLabel,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.primaryStrong,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          item.purpose,
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.onSurface,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          '신청자 ${item.requester}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: badgeBg,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      status.label,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: badgeFg,
                                      ),
                                    ),
                                  ),
                                  if (canManage) ...[
                                    const SizedBox(width: 4),
                                    IconButton(
                                      tooltip: '임시 사용 수정',
                                      visualDensity: VisualDensity.compact,
                                      icon: const Icon(
                                        Icons.edit_outlined,
                                        size: 18,
                                        color: AppColors.primaryStrong,
                                      ),
                                      onPressed: () => context.go(
                                        '/temp-use/new?edit=${item.id}',
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: '임시 사용 삭제',
                                      visualDensity: VisualDensity.compact,
                                      icon: const Icon(
                                        Icons.delete_outline,
                                        size: 18,
                                        color: AppColors.primaryStrong,
                                      ),
                                      onPressed: () => _handleDelete(item),
                                    ),
                                  ] else ...[
                                    const SizedBox(width: 10),
                                    const Icon(
                                      Icons.chevron_right,
                                      size: 18,
                                      color: AppColors.onSurfaceVariant,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                          if (idx < visibleItems.length - 1)
                            const Divider(height: 1),
                        ],
                      );
                    }),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class TempUseCreateScreen extends ConsumerStatefulWidget {
  const TempUseCreateScreen({
    super.key,
    this.editId,
    this.initialDate,
  });

  final String? editId;
  final String? initialDate;

  @override
  ConsumerState<TempUseCreateScreen> createState() =>
      _TempUseCreateScreenState();
}

class _TempUseCreateScreenState extends ConsumerState<TempUseCreateScreen> {
  late DateTime _serverNow;
  late DateTime _selectedDate;
  late TimeOfDay _startTime;
  late TimeOfDay _endTime;
  bool _userModifiedSchedule = false;
  String? _timeError;
  bool _isSubmitting = false;
  final _purposeCtrl = TextEditingController();

  bool get _isEditing => widget.editId != null && widget.editId!.isNotEmpty;

  static TimeOfDay? _parseTime(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final parts = raw.trim().split(':');
    if (parts.length < 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    return TimeOfDay(hour: h.clamp(0, 23), minute: m.clamp(0, 59));
  }

  void _applyDefaultsFromClock(DateTime now, {bool respectInitialDate = true}) {
    final defaults = computeDefaultScheduleSlots(now, allowNextDayEnd: false);
    DateTime resolvedDate = defaults.date;
    if (respectInitialDate &&
        widget.initialDate != null &&
        widget.initialDate!.trim().isNotEmpty) {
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
    _serverNow = ServerClock.now();
    if (_isEditing) {
      _selectedDate = dateOnly(_serverNow);
      _startTime = const TimeOfDay(hour: 0, minute: 0);
      _endTime = const TimeOfDay(hour: 23, minute: 30);
      final items = ref.read(tempUsesProvider);
      final target = items.where((e) => e.id == widget.editId).firstOrNull;
      if (target != null) {
        _selectedDate =
            DateTime(target.date.year, target.date.month, target.date.day);
        _startTime =
            _parseTime(target.startTime) ?? const TimeOfDay(hour: 0, minute: 0);
        _endTime =
            _parseTime(target.endTime) ?? const TimeOfDay(hour: 23, minute: 30);
        _purposeCtrl.text = target.detailPurpose;
      }
    } else {
      _applyDefaultsFromClock(_serverNow);
    }
    Future.microtask(() async {
      final fetched = await ref.read(serverTimeFetcherProvider)();
      if (!mounted) return;
      setState(() {
        _serverNow = fetched;
        if (!_isEditing && !_userModifiedSchedule) {
          _applyDefaultsFromClock(fetched);
        }
      });
    });
  }

  String _formatTime(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  bool _isValidTimeRange() {
    final startMins = _startTime.hour * 60 + _startTime.minute;
    final endMins = _endTime.hour * 60 + _endTime.minute;
    return endMins > startMins;
  }

  String? _validateSchedule() {
    if (!_isValidTimeRange()) {
      return '종료 시간은 시작 시간보다 늦어야 해요.';
    }
    if (!_isEditing) {
      final startAt = DateTime(
        _selectedDate.year,
        _selectedDate.month,
        _selectedDate.day,
        _startTime.hour,
        _startTime.minute,
      );
      if (isPastDateTimeMinute(startAt, _serverNow)) {
        return '현재 시각 이전 시간으로는 등록할 수 없어요.';
      }
    }
    return null;
  }

  @override
  void dispose() {
    _purposeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isCompact = MediaQuery.sizeOf(context).width < 768;
    final currentUser = ref.watch(currentUserProvider);
    final requesterName =
        currentUser.name.trim().isEmpty ? '김서윤' : currentUser.name.trim();

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: isCompact ? 16 : 52,
        vertical: isCompact ? 18 : 32,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 920),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '파티룸 · 임시 사용',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryStrong,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                _isEditing ? '임시 사용 수정' : '임시 사용 등록',
                style: TextStyle(
                  fontSize: isCompact ? 26 : 29,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _isEditing
                    ? '사용 날짜, 시간, 목적을 수정해 주세요.'
                    : '파티룸을 잠시 사용할 날짜와 목적만 남겨 주세요.',
                style: const TextStyle(color: AppColors.onSurfaceVariant),
              ),
              const SizedBox(height: 22),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ThemedDateField(
                        label: '사용 날짜',
                        value: _selectedDate,
                        firstDate: dateOnly(_serverNow),
                        lastDate: DateTime(_serverNow.year + 3, 12, 31),
                        onChanged: (picked) => setState(() {
                          _userModifiedSchedule = true;
                          _selectedDate = picked;
                          _timeError = _validateSchedule();
                        }),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: ThemedTimeField(
                              label: '시작 시간 (몇 시부터)',
                              value: _startTime,
                              onChanged: (picked) {
                                setState(() {
                                  _userModifiedSchedule = true;
                                  _startTime = picked;
                                  _timeError = _validateSchedule();
                                });
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ThemedTimeField(
                              label: '종료 시간 (몇 시까지)',
                              value: _endTime,
                              onChanged: (picked) {
                                setState(() {
                                  _userModifiedSchedule = true;
                                  _endTime = picked;
                                  _timeError = _validateSchedule();
                                });
                              },
                            ),
                          ),
                        ],
                      ),
                      if (_timeError != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          _timeError!,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.red.shade700,
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      const Text(
                        '사용 목적',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _purposeCtrl,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          hintText: '굿즈 정리와 포장을 위해 잠시 사용해요.',
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '신청자 $requesterName · 등록하면 파티룸 일정에 임시 사용으로 표시돼요.',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          OutlinedButton(
                            onPressed: _isSubmitting
                                ? null
                                : () => context.go('/temp-use'),
                            child: const Text('취소'),
                          ),
                          const SizedBox(width: 10),
                          FilledButton.icon(
                            onPressed: _isSubmitting
                                ? null
                                : () async {
                                    final err = _validateSchedule();
                                    if (err != null) {
                                      setState(() => _timeError = err);
                                      return;
                                    }
                                    final purpose =
                                        _purposeCtrl.text.trim().isEmpty
                                            ? '굿즈 정리와 포장을 위해 잠시 사용해요.'
                                            : _purposeCtrl.text.trim();
                                    setState(() => _isSubmitting = true);
                                    try {
                                      if (_isEditing) {
                                        await ref
                                            .read(tempUsesProvider.notifier)
                                            .updateTempUseAsync(
                                              id: widget.editId!,
                                              date: _selectedDate,
                                              detailPurpose: purpose,
                                              startTime:
                                                  _formatTime(_startTime),
                                              endTime: _formatTime(_endTime),
                                            );
                                        if (context.mounted) {
                                          context.go('/temp-use');
                                        }
                                      } else {
                                        final id = await ref
                                            .read(tempUsesProvider.notifier)
                                            .createTempUseAsync(
                                              date: _selectedDate,
                                              detailPurpose: purpose,
                                              requester: requesterName,
                                              startTime:
                                                  _formatTime(_startTime),
                                              endTime: _formatTime(_endTime),
                                            );
                                        if (context.mounted) {
                                          context.go('/temp-use/$id/complete');
                                        }
                                      }
                                    } on ApiException catch (e) {
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(content: Text(e.message)),
                                        );
                                      }
                                    } finally {
                                      if (mounted) {
                                        setState(() => _isSubmitting = false);
                                      }
                                    }
                                  },
                            icon: Icon(
                              _isEditing ? Icons.check : Icons.add,
                              size: 18,
                            ),
                            label: Text(
                              _isEditing ? '임시 사용 수정하기' : '임시 사용 등록하기',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class TempUseCompleteScreen extends ConsumerWidget {
  const TempUseCompleteScreen({super.key, required this.tempUseId});

  final String tempUseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(tempUsesProvider);
    final currentUser = ref.watch(currentUserProvider);
    final role = ref.watch(roleProvider);
    final found = items.where((e) => e.id == tempUseId);
    final item = found.isNotEmpty
        ? found.first
        : (items.isNotEmpty ? items.first : null);
    final canManage =
        item != null && canManageTempUse(item, currentUser, role);
    final status = item?.effectiveStatus ?? TempUseStatus.upcoming;
    final (badgeBg, badgeFg) = _tempUseStatusColors(status);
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
                '파티룸 · 임시 사용',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryStrong,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                '임시 사용 등록 완료',
                style: TextStyle(
                  fontSize: isCompact ? 26 : 29,
                  fontWeight: FontWeight.w700,
                ),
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
                                        color: badgeBg,
                                        borderRadius:
                                            BorderRadius.circular(24),
                                      ),
                                      child: Icon(
                                        Icons.check,
                                        size: 22,
                                        color: badgeFg,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 9,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: badgeBg,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        item.statusLabel,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: badgeFg,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                const Text(
                                  '임시 사용을 등록했어요',
                                  style: TextStyle(
                                    fontSize: 23,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                const Text(
                                  '파티룸 일정에 임시 사용으로 표시돼요.',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppColors.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          FilledButton.icon(
                            onPressed: () => context.go('/'),
                            icon: const Icon(Icons.calendar_today, size: 17),
                            label: const Text('일정에서 보기'),
                          ),
                          const SizedBox(height: 8),
                          OutlinedButton(
                            onPressed: () => context.go('/temp-use'),
                            child: const Text('임시 사용 목록으로'),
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
                              Row(
                                children: [
                                  const Expanded(
                                    child: Text(
                                      '파티룸 임시 사용',
                                      style: TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  if (canManage) ...[
                                    TextButton.icon(
                                      onPressed: () => context.go(
                                        '/temp-use/new?edit=${item.id}',
                                      ),
                                      icon: const Icon(
                                        Icons.edit_outlined,
                                        size: 16,
                                      ),
                                      label: const Text('수정'),
                                    ),
                                    TextButton.icon(
                                      onPressed: () async {
                                        final confirmed =
                                            await _confirmDeleteTempUse(
                                          context,
                                          item,
                                        );
                                        if (!confirmed || !context.mounted) {
                                          return;
                                        }
                                        try {
                                          await ref
                                              .read(tempUsesProvider.notifier)
                                              .deleteTempUseAsync(item.id);
                                          if (context.mounted) {
                                            context.go('/temp-use');
                                          }
                                        } on ApiException catch (e) {
                                          if (context.mounted) {
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              SnackBar(
                                                content: Text(e.message),
                                              ),
                                            );
                                          }
                                        }
                                      },
                                      icon: const Icon(
                                        Icons.delete_outline,
                                        size: 16,
                                      ),
                                      label: const Text('삭제'),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 14),
                              _SummaryRow(
                                label: '사용 날짜',
                                value: item.fullDateLabel,
                              ),
                              if (item.timeRangeLabel != null) ...[
                                const SizedBox(height: 9),
                                _SummaryRow(
                                  label: '사용 시간',
                                  value: item.timeRangeLabel!,
                                ),
                              ],
                              const SizedBox(height: 9),
                              _SummaryRow(
                                label: '사용 목적',
                                value: item.detailPurpose,
                              ),
                              const SizedBox(height: 9),
                              _SummaryRow(label: '신청자', value: item.requester),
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

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.onSurfaceVariant,
            ),
          ),
        ),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.onSurface,
            ),
          ),
        ),
      ],
    );
  }
}
