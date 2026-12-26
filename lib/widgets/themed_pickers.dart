import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import '../theme/app_theme.dart';
import 'web_dialog_helper.dart';

/// Shared Korean numeric calendar configuration for `table_calendar` and
/// themed date pickers.
class AppCalendarConfig {
  AppCalendarConfig._();

  static const String locale = 'ko_KR';
  static const List<String> weekdayLetters = ['일', '월', '화', '수', '목', '금', '토'];
  static const double rowHeight = 58.0;
  static const double daysOfWeekHeight = 34.0;

  static double rowHeightForWidth(double width) => width < 768 ? 45.0 : rowHeight;
  static double daysOfWeekHeightForWidth(double width) =>
      width < 768 ? 28.0 : daysOfWeekHeight;

  /// Formats [date] as `yyyy.MM` (e.g. `2026.12`).
  static String formatYearMonth(DateTime date, [dynamic _]) {
    return '${date.year}.${date.month.toString().padLeft(2, '0')}';
  }

  /// Formats [date] as `yyyy.MM.dd` (e.g. `2026.12.24`).
  static String formatFullDate(DateTime date) {
    return '${date.year}.${date.month.toString().padLeft(2, '0')}.${date.day.toString().padLeft(2, '0')}';
  }

  /// Returns the single-character Korean weekday label (`일`..`토`).
  static String weekdayText(DateTime date, [dynamic _]) {
    return weekdayLetters[date.weekday % 7];
  }

  static CalendarStyle buildCalendarStyle() {
    return const CalendarStyle(
      cellMargin: EdgeInsets.symmetric(horizontal: 6, vertical: 7),
      markerSize: 5.5,
      markerMargin: EdgeInsets.symmetric(horizontal: 1.5),
      markersOffset: PositionedOffset(bottom: 2),
      selectedDecoration: BoxDecoration(
        color: AppColors.primaryStrong,
        shape: BoxShape.circle,
      ),
      todayDecoration: BoxDecoration(
        color: AppColors.secondaryContainer,
        shape: BoxShape.circle,
      ),
      todayTextStyle: TextStyle(
        color: AppColors.primaryStrong,
        fontWeight: FontWeight.w700,
      ),
      markerDecoration: BoxDecoration(
        color: AppColors.primaryStrong,
        shape: BoxShape.circle,
      ),
    );
  }

  static Widget buildClickableHeaderTitle(
    BuildContext context,
    DateTime focusedDay, {
    required VoidCallback onTap,
  }) {
    return InkWell(
      key: const Key('calendar-header-picker-button'),
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainer,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.outlineVariant),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.calendar_month_outlined,
              size: 15,
              color: AppColors.primaryStrong,
            ),
            const SizedBox(width: 6),
            Text(
              formatYearMonth(focusedDay),
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.onSurface,
              ),
            ),
            const SizedBox(width: 2),
            const Icon(
              Icons.arrow_drop_down,
              size: 18,
              color: AppColors.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}

/// Custom pill toggle replacing Material `SegmentedButton` so labels never wrap
/// or clip on narrow widths.
class ViewModeToggle extends StatelessWidget {
  const ViewModeToggle({
    super.key,
    required this.isCalendar,
    required this.onChanged,
    this.listLabel = '일정순',
    this.calendarLabel = '캘린더',
  });

  final bool isCalendar;
  final ValueChanged<bool> onChanged;
  final String listLabel;
  final String calendarLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _SegmentButton(
            icon: Icons.list_rounded,
            label: listLabel,
            selected: !isCalendar,
            onTap: () => onChanged(false),
          ),
          _SegmentButton(
            icon: Icons.calendar_month_outlined,
            label: calendarLabel,
            selected: isCalendar,
            onTap: () => onChanged(true),
          ),
        ],
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.secondaryContainer : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected
                  ? AppColors.primaryStrong
                  : AppColors.onSurfaceVariant,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              maxLines: 1,
              softWrap: false,
              style: TextStyle(
                fontSize: 13,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected
                    ? AppColors.primaryStrong
                    : AppColors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Outlined date picker field matching the project's Material 3 pink/berry
/// theme. Opens a popup calendar card with `yyyy.MM` header, `<` / `>` month
/// navigation, rounded selected day, and `취소` / `완료` action buttons.
class ThemedDateField extends StatefulWidget {
  const ThemedDateField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.firstDate,
    this.lastDate,
  });

  final String label;
  final DateTime value;
  final ValueChanged<DateTime> onChanged;
  final DateTime? firstDate;
  final DateTime? lastDate;

  static Future<DateTime?> showPickerDialog(
    BuildContext context, {
    required DateTime initialDate,
    DateTime? firstDate,
    DateTime? lastDate,
  }) async {
    final first = firstDate ?? DateTime(2026, 1, 1);
    final last = lastDate ?? DateTime(2027, 12, 31);
    final picked = await showWebDialog<DateTime>(
      context: context,
      barrierColor: Colors.black26,
      builder: (ctx) => _ThemedCalendarDialog(
        initialDate: initialDate,
        firstDate: first,
        lastDate: last,
      ),
    );
    if (picked == null) return null;
    return DateTime(picked.year, picked.month, picked.day);
  }

  @override
  State<ThemedDateField> createState() => _ThemedDateFieldState();
}

class _ThemedDateFieldState extends State<ThemedDateField> {
  bool _isOpen = false;

  Future<void> _openPicker() async {
    setState(() => _isOpen = true);
    final picked = await ThemedDateField.showPickerDialog(
      context,
      initialDate: widget.value,
      firstDate: widget.firstDate,
      lastDate: widget.lastDate,
    );
    if (mounted) {
      setState(() => _isOpen = false);
      if (picked != null) {
        widget.onChanged(picked);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return _OutlinedPickerField(
      icon: Icons.calendar_today_outlined,
      label: widget.label,
      value: AppCalendarConfig.formatFullDate(widget.value),
      isOpen: _isOpen,
      onTap: _openPicker,
      scheme: scheme,
    );
  }
}

/// Outlined 24-hour time picker field with 30-minute interval dropdown
/// (`00:00`–`23:30`).
class ThemedTimeField extends StatefulWidget {
  const ThemedTimeField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final TimeOfDay value;
  final ValueChanged<TimeOfDay> onChanged;

  static List<TimeOfDay> buildSlots() {
    return List<TimeOfDay>.generate(
      48,
      (i) => TimeOfDay(hour: i ~/ 2, minute: (i % 2) * 30),
    );
  }

  static String formatTime(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  @override
  State<ThemedTimeField> createState() => _ThemedTimeFieldState();
}

class _ThemedTimeFieldState extends State<ThemedTimeField> {
  bool _isOpen = false;

  Future<void> _openPicker() async {
    setState(() => _isOpen = true);
    final picked = await showWebDialog<TimeOfDay>(
      context: context,
      barrierColor: Colors.black26,
      builder: (ctx) => _ThemedTimeDropdownDialog(initialTime: widget.value),
    );
    if (mounted) {
      setState(() => _isOpen = false);
      if (picked != null) {
        widget.onChanged(picked);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return _OutlinedPickerField(
      icon: Icons.schedule,
      label: widget.label,
      value: ThemedTimeField.formatTime(widget.value),
      isOpen: _isOpen,
      onTap: _openPicker,
      scheme: scheme,
    );
  }
}

class _OutlinedPickerField extends StatelessWidget {
  const _OutlinedPickerField({
    required this.icon,
    required this.label,
    required this.value,
    required this.isOpen,
    required this.onTap,
    required this.scheme,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool isOpen;
  final VoidCallback onTap;
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isOpen ? scheme.primary : scheme.outlineVariant,
            width: isOpen ? 1.8 : 1.2,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 18,
              color: isOpen ? scheme.primary : scheme.onSurfaceVariant,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: scheme.onSurfaceVariant,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 1),
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Icon(
              isOpen ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
              size: 20,
              color: scheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}

class _ThemedCalendarDialog extends StatefulWidget {
  const _ThemedCalendarDialog({
    required this.initialDate,
    required this.firstDate,
    required this.lastDate,
  });

  final DateTime initialDate;
  final DateTime firstDate;
  final DateTime lastDate;

  @override
  State<_ThemedCalendarDialog> createState() => _ThemedCalendarDialogState();
}

class _ThemedCalendarDialogState extends State<_ThemedCalendarDialog> {
  late DateTime _selectedDate;
  late DateTime _focusedMonth;

  @override
  void initState() {
    super.initState();
    _selectedDate = DateTime(
      widget.initialDate.year,
      widget.initialDate.month,
      widget.initialDate.day,
    );
    _focusedMonth = DateTime(_selectedDate.year, _selectedDate.month, 1);
  }

  void _changeMonth(int delta) {
    final next = DateTime(_focusedMonth.year, _focusedMonth.month + delta, 1);
    final minMonth = DateTime(widget.firstDate.year, widget.firstDate.month, 1);
    final maxMonth = DateTime(widget.lastDate.year, widget.lastDate.month, 1);
    if (delta < 0 && next.isBefore(minMonth)) return;
    if (delta > 0 && next.isAfter(maxMonth)) return;
    setState(() => _focusedMonth = next);
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  bool _isInRange(DateTime day) {
    final d = DateTime(day.year, day.month, day.day);
    final first = DateTime(
      widget.firstDate.year,
      widget.firstDate.month,
      widget.firstDate.day,
    );
    final last = DateTime(
      widget.lastDate.year,
      widget.lastDate.month,
      widget.lastDate.day,
    );
    return !d.isBefore(first) && !d.isAfter(last);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final size = MediaQuery.sizeOf(context);
    final isCompact = size.width < 600;
    final horizontalInset = isCompact ? 16.0 : 32.0;
    final targetWidth = (size.width - horizontalInset * 2).clamp(240.0, 340.0);
    final today = DateTime.now();

    final firstOfMonth = DateTime(_focusedMonth.year, _focusedMonth.month, 1);
    final startOffset = firstOfMonth.weekday % 7;
    final daysInMonth =
        DateTime(_focusedMonth.year, _focusedMonth.month + 1, 0).day;
    final totalCells = ((startOffset + daysInMonth + 6) ~/ 7) * 7;
    final gridStart = firstOfMonth.subtract(Duration(days: startOffset));

    return Dialog(
      insetPadding: EdgeInsets.symmetric(
        horizontal: horizontalInset,
        vertical: isCompact ? 16 : 24,
      ),
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: size.height * 0.85),
        child: SizedBox(
          width: targetWidth,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              isCompact ? 14 : 18,
              18,
              isCompact ? 14 : 18,
              16,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
              Row(
                children: [
                  Text(
                    AppCalendarConfig.formatYearMonth(_focusedMonth),
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: '이전 달',
                    onPressed: () => _changeMonth(-1),
                    icon: const Icon(Icons.chevron_left, size: 20),
                    visualDensity: VisualDensity.compact,
                  ),
                  IconButton(
                    tooltip: '다음 달',
                    onPressed: () => _changeMonth(1),
                    icon: const Icon(Icons.chevron_right, size: 20),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: AppCalendarConfig.weekdayLetters
                    .map(
                      (wd) => Expanded(
                        child: Center(
                          child: Text(
                            wd,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 8),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: totalCells,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: 4,
                  crossAxisSpacing: 4,
                ),
                itemBuilder: (context, index) {
                  final day = gridStart.add(Duration(days: index));
                  final isCurrentMonth = day.month == _focusedMonth.month;
                  final enabled = isCurrentMonth && _isInRange(day);
                  final isSelected = _isSameDay(day, _selectedDate);
                  final isToday = _isSameDay(day, today);

                  return InkWell(
                    onTap: enabled
                        ? () => setState(() => _selectedDate = day)
                        : null,
                    borderRadius: BorderRadius.circular(20),
                    child: Center(
                      child: Container(
                        width: 34,
                        height: 34,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isSelected
                              ? scheme.primary
                              : isToday
                                  ? scheme.primaryContainer
                                  : Colors.transparent,
                        ),
                        child: Text(
                          '${day.day}',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: isSelected || isToday
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: isSelected
                                ? scheme.onPrimary
                                : !isCurrentMonth || !enabled
                                    ? scheme.outlineVariant
                                    : scheme.onSurface,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('취소'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: scheme.primary,
                        foregroundColor: scheme.onPrimary,
                      ),
                      onPressed: () => Navigator.of(context).pop(_selectedDate),
                      child: const Text('완료'),
                    ),
                  ),
                ],
              ),
            ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ThemedTimeDropdownDialog extends StatefulWidget {
  const _ThemedTimeDropdownDialog({required this.initialTime});

  final TimeOfDay initialTime;

  @override
  State<_ThemedTimeDropdownDialog> createState() =>
      _ThemedTimeDropdownDialogState();
}

class _ThemedTimeDropdownDialogState extends State<_ThemedTimeDropdownDialog> {
  late final ScrollController _scrollController;
  late final List<TimeOfDay> _slots;

  @override
  void initState() {
    super.initState();
    _slots = ThemedTimeField.buildSlots();
    final initialIndex = _slots.indexWhere(
      (s) =>
          s.hour == widget.initialTime.hour &&
          s.minute == widget.initialTime.minute,
    );
    final offset = initialIndex > 2 ? (initialIndex - 2) * 42.0 : 0.0;
    _scrollController = ScrollController(initialScrollOffset: offset);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final size = MediaQuery.sizeOf(context);
    final isCompact = size.width < 600;
    final horizontalInset = isCompact ? 16.0 : 32.0;
    final targetWidth = (size.width - horizontalInset * 2).clamp(180.0, 240.0);
    final targetMaxHeight = (size.height * 0.6).clamp(180.0, 320.0);
    return Dialog(
      insetPadding: EdgeInsets.symmetric(
        horizontal: horizontalInset,
        vertical: isCompact ? 16 : 24,
      ),
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: targetWidth,
          maxHeight: targetMaxHeight,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: ListView.builder(
            controller: _scrollController,
            itemCount: _slots.length,
            itemExtent: 42,
            itemBuilder: (context, index) {
              final slot = _slots[index];
              final isSelected = slot.hour == widget.initialTime.hour &&
                  slot.minute == widget.initialTime.minute;
              return InkWell(
                onTap: () => Navigator.of(context).pop(slot),
                child: Container(
                  margin:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? scheme.primaryContainer
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Text(
                        ThemedTimeField.formatTime(slot),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight:
                              isSelected ? FontWeight.w700 : FontWeight.w500,
                          color:
                              isSelected ? scheme.primary : scheme.onSurface,
                        ),
                      ),
                      const Spacer(),
                      if (isSelected)
                        Icon(
                          Icons.check,
                          size: 16,
                          color: scheme.primary,
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
