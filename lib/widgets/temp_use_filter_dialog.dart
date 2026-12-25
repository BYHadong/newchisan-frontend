import 'package:flutter/material.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import 'responsive_dialog.dart';
import 'web_dialog_helper.dart';

class TempUseFilterOptions {
  const TempUseFilterOptions({
    this.sort = '사용일순',
    this.status = '전체',
    this.owner = '전체',
  });

  /// `사용일순` (asc) or `최신순` (desc).
  final String sort;

  /// `전체`, `예정`, `사용 중`, `사용 완료`.
  final String status;

  /// `전체`, `내 등록만`.
  final String owner;

  bool get hasActiveFilters =>
      sort != '사용일순' || status != '전체' || owner != '전체';

  int get activeCount =>
      (sort != '사용일순' ? 1 : 0) +
      (status != '전체' ? 1 : 0) +
      (owner != '전체' ? 1 : 0);

  TempUseFilterOptions copyWith({
    String? sort,
    String? status,
    String? owner,
  }) {
    return TempUseFilterOptions(
      sort: sort ?? this.sort,
      status: status ?? this.status,
      owner: owner ?? this.owner,
    );
  }

  static int _compareAsc(TempUseItem a, TempUseItem b) {
    final aDate = DateTime(a.date.year, a.date.month, a.date.day);
    final bDate = DateTime(b.date.year, b.date.month, b.date.day);
    final dateCmp = aDate.compareTo(bDate);
    if (dateCmp != 0) return dateCmp;

    final aTime = a.startTime;
    final bTime = b.startTime;
    if (aTime == null && bTime != null) return 1;
    if (aTime != null && bTime == null) return -1;
    if (aTime != null && bTime != null) {
      final timeCmp = aTime.compareTo(bTime);
      if (timeCmp != 0) return timeCmp;
    }

    final aId = int.tryParse(a.id);
    final bId = int.tryParse(b.id);
    if (aId != null && bId != null) return aId.compareTo(bId);
    return a.id.compareTo(b.id);
  }

  static int _compareDesc(TempUseItem a, TempUseItem b) {
    final aDate = DateTime(a.date.year, a.date.month, a.date.day);
    final bDate = DateTime(b.date.year, b.date.month, b.date.day);
    final dateCmp = bDate.compareTo(aDate);
    if (dateCmp != 0) return dateCmp;

    final aTime = a.startTime;
    final bTime = b.startTime;
    if (aTime == null && bTime != null) return 1;
    if (aTime != null && bTime == null) return -1;
    if (aTime != null && bTime != null) {
      final timeCmp = bTime.compareTo(aTime);
      if (timeCmp != 0) return timeCmp;
    }

    final aId = int.tryParse(a.id);
    final bId = int.tryParse(b.id);
    if (aId != null && bId != null) return bId.compareTo(aId);
    return b.id.compareTo(a.id);
  }

  List<TempUseItem> apply(
    List<TempUseItem> items, {
    required String userId,
    required String userName,
    DateTime? now,
  }) {
    final refNow = now ?? DateTime.now();
    bool isMine(TempUseItem item) {
      final creatorId = item.createdById?.trim() ?? '';
      if (creatorId.isNotEmpty) {
        return userId.isNotEmpty && creatorId == userId;
      }
      return userName.trim().isNotEmpty &&
          item.requester.trim() == userName.trim();
    }

    final filtered = items.where((item) {
      final effective = item.effectiveStatusAt(refNow);
      if (status == '예정' && effective != TempUseStatus.upcoming) {
        return false;
      }
      if (status == '사용 중' && effective != TempUseStatus.inProgress) {
        return false;
      }
      if (status == '사용 완료' && effective != TempUseStatus.completed) {
        return false;
      }
      if (owner == '내 등록만' && !isMine(item)) {
        return false;
      }
      return true;
    }).toList();

    filtered.sort(sort == '최신순' ? _compareDesc : _compareAsc);
    return filtered;
  }
}

class TempUseFilterDialog extends StatefulWidget {
  const TempUseFilterDialog({
    super.key,
    required this.initialOptions,
  });

  final TempUseFilterOptions initialOptions;

  static Future<TempUseFilterOptions?> show(
    BuildContext context, {
    required TempUseFilterOptions initialOptions,
  }) {
    return showWebDialog<TempUseFilterOptions>(
      context: context,
      builder: (_) => TempUseFilterDialog(initialOptions: initialOptions),
    );
  }

  @override
  State<TempUseFilterDialog> createState() => _TempUseFilterDialogState();
}

class _TempUseFilterDialogState extends State<TempUseFilterDialog> {
  static const _sorts = ['사용일순', '최신순'];
  static const _statuses = ['전체', '예정', '사용 중', '사용 완료'];
  static const _owners = ['전체', '내 등록만'];

  late String _sort;
  late String _status;
  late String _owner;

  @override
  void initState() {
    super.initState();
    _sort = widget.initialOptions.sort;
    _status = widget.initialOptions.status;
    _owner = widget.initialOptions.owner;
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
        ResponsiveChipGroup(
          chips: [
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
    return ResponsiveAlertDialog(
      maxContentWidth: 520,
      title: const Text('임시 사용 필터'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _section('정렬', _sorts, _sort, (v) => _sort = v),
          const SizedBox(height: 16),
          _section('상태', _statuses, _status, (v) => _status = v),
          const SizedBox(height: 16),
          _section('등록자', _owners, _owner, (v) => _owner = v),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () {
            setState(() {
              _sort = '사용일순';
              _status = '전체';
              _owner = '전체';
            });
          },
          child: const Text('초기화'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('취소'),
        ),
        FilledButton(
          onPressed: () {
            Navigator.of(context).pop(
              TempUseFilterOptions(
                sort: _sort,
                status: _status,
                owner: _owner,
              ),
            );
          },
          child: const Text('적용'),
        ),
      ],
    );
  }
}
