import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:table_calendar/table_calendar.dart';
import '../core/api_client.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/app_image.dart';
import '../widgets/reservation_detail_panel.dart';
import '../widgets/schedule_filter_dialog.dart';
import '../widgets/themed_pickers.dart';

class ScheduleScreen extends ConsumerStatefulWidget {
  const ScheduleScreen({super.key});

  @override
  ConsumerState<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends ConsumerState<ScheduleScreen> {
  bool _showCalendar = false;
  ScheduleFilterOptions _filter = const ScheduleFilterOptions();
  String? _loadError;
  DateTime _focusedDay =
      ApiConfig.requireAuthOnStart ? DateTime.now() : DateTime(2026, 11, 14);
  DateTime _selectedDay =
      ApiConfig.requireAuthOnStart ? DateTime.now() : DateTime(2026, 11, 14);

  @override
  void initState() {
    super.initState();
    Future.microtask(_loadInitial);
  }

  Future<void> _loadInitial() async {
    if (!mounted) return;
    setState(() => _loadError = null);
    await ref.read(currentUserProvider.notifier).refreshMeAsync();
    try {
      await ref
          .read(reservationsProvider.notifier)
          .refreshFromApi(rethrowError: true);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => _loadError = e.message);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _loadError = '일정을 불러오지 못했습니다.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final role = ref.watch(roleProvider);
    final allReservations = ref.watch(reservationsProvider);
    final currentUser = ref.watch(currentUserProvider);
    final reservations = _filter.apply(
      allReservations,
      userId: currentUser.id,
      userName: currentUser.name,
    );
    final tempUses = ref.watch(tempUsesProvider);
    final selectedId = ref.watch(selectedReservationIdProvider);
    final width = MediaQuery.sizeOf(context).width;
    final isSplit = width >= 1024;
    final isCompact = width < 768;

    final visibleReservations = _showCalendar
        ? reservations.where((r) => r.occursOnDay(_selectedDay)).toList()
        : reservations;

    final selected = visibleReservations.isEmpty
        ? (reservations.isEmpty ? null : reservations.first)
        : visibleReservations.firstWhere(
            (r) => r.id == selectedId,
            orElse: () => visibleReservations.first,
          );

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: isCompact ? 16 : 52,
        vertical: isCompact ? 18 : 32,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 5,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '다가오는 일정',
                            style: TextStyle(
                              fontSize: isCompact ? 28 : 36,
                              fontWeight: FontWeight.w700,
                              color: AppColors.onSurface,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '예약이 등록된 일정만 표시돼요.',
                            style: TextStyle(
                              fontSize: isCompact ? 12 : 14,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (role != UserRole.general)
                      FilledButton.icon(
                        onPressed: () => context.go('/reservations/new'),
                        icon: const Icon(Icons.add, size: 18),
                        label: Text(isCompact ? '새 예약' : '새 예약 만들기'),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.surfaceLowest,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: AppColors.outlineVariant),
                    ),
                    padding: EdgeInsets.all(isCompact ? 8 : 12),
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          child: Row(
                            children: [
                              Text(
                                '예약 ${reservations.length}개',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.onSurface,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Badge(
                                isLabelVisible: _filter.hasActiveFilters,
                                label: Text('${_filter.activeCount}'),
                                child: IconButton(
                                  tooltip: '일정 필터',
                                  visualDensity: VisualDensity.compact,
                                  icon: const Icon(Icons.tune, size: 20),
                                  onPressed: () async {
                                    final result =
                                        await ScheduleFilterDialog.show(
                                      context,
                                      initialOptions: _filter,
                                    );
                                    if (result != null && mounted) {
                                      setState(() => _filter = result);
                                    }
                                  },
                                ),
                              ),
                              const Spacer(),
                              Flexible(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerRight,
                                  child: ViewModeToggle(
                                    isCalendar: _showCalendar,
                                    listLabel: '일정순',
                                    calendarLabel: '캘린더',
                                    onChanged: (v) =>
                                        setState(() => _showCalendar = v),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Divider(height: 1),
                        if (_showCalendar) ...[
                          TableCalendar<Object>(
                            locale: AppCalendarConfig.locale,
                            firstDay: DateTime(2026, 1, 1),
                            lastDay: DateTime(2027, 12, 31),
                            focusedDay: _focusedDay,
                            rowHeight: AppCalendarConfig.rowHeight,
                            daysOfWeekHeight:
                                AppCalendarConfig.daysOfWeekHeight,
                            selectedDayPredicate: (d) =>
                                isSameDay(d, _selectedDay),
                            eventLoader: (day) {
                              final resEvents = reservations.where(
                                (r) => r.occursOnDay(day),
                              );
                              final tempEvents = tempUses.where(
                                (t) => isSameDay(t.date, day),
                              );
                              return [...resEvents, ...tempEvents];
                            },
                            onDaySelected: (sel, foc) {
                              setState(() {
                                _selectedDay = sel;
                                _focusedDay = foc;
                              });
                              final dayRes = reservations.where(
                                (r) => r.occursOnDay(sel),
                              );
                              if (dayRes.isNotEmpty) {
                                ref
                                    .read(
                                        selectedReservationIdProvider.notifier)
                                    .select(dayRes.first.id);
                              }
                            },
                            onHeaderTapped: (day) async {
                              final picked =
                                  await ThemedDateField.showPickerDialog(
                                context,
                                initialDate: _selectedDay,
                                firstDate: DateTime(2026, 1, 1),
                                lastDate: DateTime(2027, 12, 31),
                              );
                              if (picked != null && mounted) {
                                setState(() {
                                  _selectedDay = picked;
                                  _focusedDay = picked;
                                });
                              }
                            },
                            calendarStyle:
                                AppCalendarConfig.buildCalendarStyle(),
                            headerStyle: const HeaderStyle(
                              formatButtonVisible: false,
                              titleCentered: true,
                              titleTextFormatter:
                                  AppCalendarConfig.formatYearMonth,
                            ),
                            daysOfWeekStyle: const DaysOfWeekStyle(
                              dowTextFormatter: AppCalendarConfig.weekdayText,
                            ),
                            calendarBuilders: CalendarBuilders(
                              headerTitleBuilder: (ctx, day) =>
                                  AppCalendarConfig.buildClickableHeaderTitle(
                                ctx,
                                day,
                                onTap: () async {
                                  final picked =
                                      await ThemedDateField.showPickerDialog(
                                    context,
                                    initialDate: _selectedDay,
                                    firstDate: DateTime(2026, 1, 1),
                                    lastDate: DateTime(2027, 12, 31),
                                  );
                                  if (picked != null && mounted) {
                                    setState(() {
                                      _selectedDay = picked;
                                      _focusedDay = picked;
                                    });
                                  }
                                },
                              ),
                            ),
                          ),
                          const Divider(height: 1),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${_selectedDay.month}월 ${_selectedDay.day}일 (${AppCalendarConfig.weekdayText(_selectedDay, AppCalendarConfig.locale)}) 일정 ${visibleReservations.length}개',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                                if (role != UserRole.general)
                                  TextButton.icon(
                                    onPressed: () {
                                      final iso =
                                          '${_selectedDay.year}-${_selectedDay.month.toString().padLeft(2, '0')}-${_selectedDay.day.toString().padLeft(2, '0')}';
                                      context.go('/reservations/new?date=$iso');
                                    },
                                    icon: const Icon(Icons.add, size: 16),
                                    label: const Text('이 날짜로 새 예약'),
                                  ),
                              ],
                            ),
                          ),
                          const Divider(height: 1),
                        ],
                        Expanded(
                          child: visibleReservations.isEmpty
                              ? Center(
                                  child: _loadError != null &&
                                          reservations.isEmpty
                                      ? Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              _loadError!,
                                              style: const TextStyle(
                                                fontSize: 14,
                                                color:
                                                    AppColors.onSurfaceVariant,
                                              ),
                                            ),
                                            const SizedBox(height: 12),
                                            OutlinedButton.icon(
                                              onPressed: _loadInitial,
                                              icon: const Icon(
                                                Icons.refresh,
                                                size: 16,
                                              ),
                                              label: const Text('다시 시도'),
                                            ),
                                          ],
                                        )
                                      : Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              _showCalendar
                                                  ? '선택한 날짜에 등록된 일정이 없습니다.'
                                                  : '등록된 일정이 없습니다.',
                                              style: const TextStyle(
                                                fontSize: 14,
                                                color:
                                                    AppColors.onSurfaceVariant,
                                              ),
                                            ),
                                            if (_showCalendar &&
                                                role != UserRole.general) ...[
                                              const SizedBox(height: 10),
                                              OutlinedButton.icon(
                                                onPressed: () {
                                                  final iso =
                                                      '${_selectedDay.year}-${_selectedDay.month.toString().padLeft(2, '0')}-${_selectedDay.day.toString().padLeft(2, '0')}';
                                                  context.go(
                                                      '/reservations/new?date=$iso');
                                                },
                                                icon: const Icon(
                                                  Icons.add,
                                                  size: 16,
                                                ),
                                                label: const Text(
                                                    '이 날짜로 새 예약 만들기'),
                                              ),
                                            ],
                                          ],
                                        ),
                                )
                              : ListView.separated(
                                  itemCount: visibleReservations.length,
                            separatorBuilder: (_, _) =>
                                const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final item = visibleReservations[index];
                              final isSelected =
                                  isSplit && selected?.id == item.id;
                              return InkWell(
                                borderRadius: BorderRadius.circular(16),
                                onTap: () {
                                  ref
                                      .read(selectedReservationIdProvider
                                          .notifier)
                                      .select(item.id);
                                  if (!isSplit) {
                                    context.go('/reservations/${item.id}');
                                  }
                                },
                                child: Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: isCompact ? 10 : 18,
                                    vertical: isCompact ? 10 : 14,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? AppColors.surfaceContainerHigh
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              item.scheduleDateLabel,
                                              style: TextStyle(
                                                fontSize: isCompact ? 11 : 12,
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.primaryStrong,
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              item.title,
                                              style: TextStyle(
                                                fontSize: isCompact ? 16 : 18,
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.onSurface,
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              item.description,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: isCompact ? 11 : 12,
                                                color:
                                                    AppColors.onSurfaceVariant,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(12),
                                        child: AppImage(
                                          source: item.imageAsset,
                                          width: isCompact ? 55 : 112,
                                          height: isCompact ? 54 : 88,
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      const Icon(
                                        Icons.chevron_right,
                                        size: 18,
                                        color: AppColors.onSurfaceVariant,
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
              ],
            ),
          ),
          if (isSplit && selected != null) ...[
            const SizedBox(width: 32),
            SizedBox(
              width: width > 1400 ? 580 : 460,
              child: ReservationDetailPanel(reservation: selected),
            ),
          ],
        ],
      ),
    );
  }
}
