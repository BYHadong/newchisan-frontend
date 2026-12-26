import 'package:flutter/material.dart';

import '../models/models.dart';
import '../theme/app_theme.dart';
import 'responsive_dialog.dart';
import 'web_dialog_helper.dart';

class NoticeFilterOptions {
  const NoticeFilterOptions({
    this.sort = '최신순',
    this.category = '전체',
    this.importance = '전체',
  });

  /// `'최신순'` or `'오래된순'`.
  final String sort;

  /// `'전체'`, `'예약 안내'`, `'이용 수칙'`, `'시설/장비'`, or `'일반 공지'`.
  final String category;

  /// `'전체'` or `'중요 공지만'`.
  final String importance;

  bool get hasActiveFilters =>
      sort != '최신순' || category != '전체' || importance != '전체';

  int get activeCount =>
      (sort != '최신순' ? 1 : 0) +
      (category != '전체' ? 1 : 0) +
      (importance != '전체' ? 1 : 0);

  NoticeFilterOptions copyWith({
    String? sort,
    String? category,
    String? importance,
  }) {
    return NoticeFilterOptions(
      sort: sort ?? this.sort,
      category: category ?? this.category,
      importance: importance ?? this.importance,
    );
  }

  List<NoticeItem> apply(List<NoticeItem> items, {String query = ''}) {
    final q = query.trim().toLowerCase();
    final filtered = items.where((n) {
      if (category != '전체' && n.displayCategoryLabel != category) {
        return false;
      }
      if (importance == '중요 공지만' && !n.isPinned) {
        return false;
      }
      if (q.isNotEmpty) {
        final matchesTitle = n.title.toLowerCase().contains(q);
        final matchesContent = n.content.toLowerCase().contains(q);
        final matchesAuthor = n.authorName.toLowerCase().contains(q);
        if (!matchesTitle && !matchesContent && !matchesAuthor) {
          return false;
        }
      }
      return true;
    }).toList();

    filtered.sort((a, b) {
      // Keep pinned notices prioritized at the top regardless of sort direction.
      if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
      final dateCmp = sort == '오래된순'
          ? a.createdAt.compareTo(b.createdAt)
          : b.createdAt.compareTo(a.createdAt);
      if (dateCmp != 0) return dateCmp;
      final ai = int.tryParse(a.id);
      final bi = int.tryParse(b.id);
      if (ai != null && bi != null) {
        return sort == '오래된순' ? ai.compareTo(bi) : bi.compareTo(ai);
      }
      return sort == '오래된순' ? a.id.compareTo(b.id) : b.id.compareTo(a.id);
    });
    return filtered;
  }
}

class NoticeFilterDialog extends StatefulWidget {
  const NoticeFilterDialog({super.key, required this.initialOptions});

  final NoticeFilterOptions initialOptions;

  static Future<NoticeFilterOptions?> show(
    BuildContext context, {
    required NoticeFilterOptions initialOptions,
  }) {
    return showWebDialog<NoticeFilterOptions>(
      context: context,
      builder: (_) => NoticeFilterDialog(initialOptions: initialOptions),
    );
  }

  @override
  State<NoticeFilterDialog> createState() => _NoticeFilterDialogState();
}

class _NoticeFilterDialogState extends State<NoticeFilterDialog> {
  static const _sorts = ['최신순', '오래된순'];
  static const _categories = ['전체', '예약 안내', '이용 수칙', '시설/장비', '일반 공지'];
  static const _importances = ['전체', '중요 공지만'];

  late String _sort;
  late String _category;
  late String _importance;

  @override
  void initState() {
    super.initState();
    _sort = widget.initialOptions.sort;
    _category = widget.initialOptions.category;
    _importance = widget.initialOptions.importance;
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
      maxContentWidth: 560,
      title: const Text('공지사항 필터'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _section('정렬', _sorts, _sort, (v) => _sort = v),
          const SizedBox(height: 16),
          _section('카테고리', _categories, _category, (v) => _category = v),
          const SizedBox(height: 16),
          _section(
            '중요도',
            _importances,
            _importance,
            (v) => _importance = v,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => setState(() {
            _sort = '최신순';
            _category = '전체';
            _importance = '전체';
          }),
          child: const Text('초기화'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('취소'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(
            NoticeFilterOptions(
              sort: _sort,
              category: _category,
              importance: _importance,
            ),
          ),
          child: const Text('적용'),
        ),
      ],
    );
  }
}
