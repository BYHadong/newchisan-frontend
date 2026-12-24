import 'package:flutter/material.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';

class ScheduleFilterOptions {
  const ScheduleFilterOptions({
    this.sort = '일정순',
    this.status = '전체',
    this.participation = '전체',
  });

  /// `일정순` or `최근 등록순`.
  final String sort;

  /// `전체`, `모집 중`, `마감`.
  final String status;

  /// `전체`, `참가 중`, `미참가`.
  final String participation;

  bool get hasActiveFilters =>
      sort != '일정순' || status != '전체' || participation != '전체';

  int get activeCount =>
      (sort != '일정순' ? 1 : 0) +
      (status != '전체' ? 1 : 0) +
      (participation != '전체' ? 1 : 0);

  ScheduleFilterOptions copyWith({
    String? sort,
    String? status,
    String? participation,
  }) {
    return ScheduleFilterOptions(
      sort: sort ?? this.sort,
      status: status ?? this.status,
      participation: participation ?? this.participation,
    );
  }

  /// Applies status / participation filters and sort to [items].
  List<Reservation> apply(
    List<Reservation> items, {
    required String userId,
    required String userName,
  }) {
    bool isMine(Reservation r) => r.participants.any(
          (p) =>
              !p.isGuest &&
              ((userId.isNotEmpty && p.userId == userId) ||
                  (userName.trim().isNotEmpty && p.name == userName)),
        );
    final filtered = items.where((r) {
      if (status == '모집 중' && r.status != '모집 중') return false;
      if (status == '마감' && !r.status.contains('마감')) return false;
      if (participation == '참가 중' && !isMine(r)) return false;
      if (participation == '미참가' && isMine(r)) return false;
      return true;
    }).toList();
    if (sort == '최근 등록순') {
      filtered.sort((a, b) {
        final ai = int.tryParse(a.id);
        final bi = int.tryParse(b.id);
        if (ai != null && bi != null) return bi.compareTo(ai);
        return b.id.compareTo(a.id);
      });
    } else {
      filtered.sort((a, b) => a.startDate.compareTo(b.startDate));
    }
    return filtered;
  }
}

class ScheduleFilterDialog extends StatefulWidget {
  const ScheduleFilterDialog({super.key, required this.initialOptions});

  final ScheduleFilterOptions initialOptions;

  static Future<ScheduleFilterOptions?> show(
    BuildContext context, {
    required ScheduleFilterOptions initialOptions,
  }) {
    return showDialog<ScheduleFilterOptions>(
      context: context,
      builder: (_) => ScheduleFilterDialog(initialOptions: initialOptions),
    );
  }

  @override
  State<ScheduleFilterDialog> createState() => _ScheduleFilterDialogState();
}

class _ScheduleFilterDialogState extends State<ScheduleFilterDialog> {
  static const _sorts = ['일정순', '최근 등록순'];
  static const _statuses = ['전체', '모집 중', '마감'];
  static const _participations = ['전체', '참가 중', '미참가'];

  late String _sort;
  late String _status;
  late String _participation;

  @override
  void initState() {
    super.initState();
    _sort = widget.initialOptions.sort;
    _status = widget.initialOptions.status;
    _participation = widget.initialOptions.participation;
  }

  Widget _section(
    String title,
    List<String> options,
    String selected,
    ValueChanged<String> onChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final option in options)
              ChoiceChip(
                label: Text(option),
                selected: selected == option,
                selectedColor: AppColors.secondaryContainer,
                onSelected: (_) => setState(() => onChanged(option)),
              ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isCompact = screenWidth < 600;
    final dialogMaxWidth = (screenWidth - 80).clamp(280.0, 500.0);

    return AlertDialog(
      insetPadding: EdgeInsets.symmetric(
        horizontal: isCompact ? 16 : 40,
        vertical: 24,
      ),
      title: const Text(
        '일정 필터',
        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
      ),
      content: SizedBox(
        width: dialogMaxWidth,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _section('정렬', _sorts, _sort, (v) => _sort = v),
              const SizedBox(height: 16),
              _section('모집 상태', _statuses, _status, (v) => _status = v),
              const SizedBox(height: 16),
              _section(
                '참가 여부',
                _participations,
                _participation,
                (v) => _participation = v,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => setState(() {
            _sort = '일정순';
            _status = '전체';
            _participation = '전체';
          }),
          child: const Text('초기화'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('취소'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(
            ScheduleFilterOptions(
              sort: _sort,
              status: _status,
              participation: _participation,
            ),
          ),
          child: const Text('적용'),
        ),
      ],
    );
  }
}
