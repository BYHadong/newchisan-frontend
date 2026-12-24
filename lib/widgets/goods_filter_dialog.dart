import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class GoodsFilterOptions {
  const GoodsFilterOptions({
    this.searchTarget = '전체',
    this.receiptStatus = '전체',
  });

  final String searchTarget;
  final String receiptStatus;

  bool get hasActiveFilters =>
      searchTarget != '전체' || receiptStatus != '전체';

  int get activeCount =>
      (searchTarget != '전체' ? 1 : 0) + (receiptStatus != '전체' ? 1 : 0);

  GoodsFilterOptions copyWith({
    String? searchTarget,
    String? receiptStatus,
  }) {
    return GoodsFilterOptions(
      searchTarget: searchTarget ?? this.searchTarget,
      receiptStatus: receiptStatus ?? this.receiptStatus,
    );
  }
}

class GoodsFilterDialog extends StatefulWidget {
  const GoodsFilterDialog({
    super.key,
    required this.initialOptions,
  });

  final GoodsFilterOptions initialOptions;

  static Future<GoodsFilterOptions?> show(
    BuildContext context, {
    required GoodsFilterOptions initialOptions,
  }) {
    return showDialog<GoodsFilterOptions>(
      context: context,
      builder: (_) => GoodsFilterDialog(initialOptions: initialOptions),
    );
  }

  @override
  State<GoodsFilterDialog> createState() => _GoodsFilterDialogState();
}

class _GoodsFilterDialogState extends State<GoodsFilterDialog> {
  static const _searchTargets = ['전체', '굿즈명', '전달자', '수령자'];
  static const _receiptStatuses = ['전체', '수령 대기', '수령 완료'];

  late String _searchTarget;
  late String _receiptStatus;

  @override
  void initState() {
    super.initState();
    _searchTarget = widget.initialOptions.searchTarget;
    _receiptStatus = widget.initialOptions.receiptStatus;
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isCompact = screenWidth < 600;
    final dialogWidth = isCompact
        ? (screenWidth - 64).clamp(240.0, 500.0)
        : (screenWidth - 80).clamp(320.0, 500.0);

    return AlertDialog(
      insetPadding: EdgeInsets.symmetric(
        horizontal: isCompact ? 16 : 40,
        vertical: 24,
      ),
      title: const Text(
        '굿즈 필터',
        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
      ),
      content: SizedBox(
        width: dialogWidth,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '검색 대상',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _searchTargets.map((target) {
                return ChoiceChip(
                  label: Text(target),
                  selected: _searchTarget == target,
                  selectedColor: AppColors.secondaryContainer,
                  onSelected: (_) => setState(() => _searchTarget = target),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            const Text(
              '수령 상태',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _receiptStatuses.map((status) {
                return ChoiceChip(
                  label: Text(status),
                  selected: _receiptStatus == status,
                  selectedColor: AppColors.secondaryContainer,
                  onSelected: (_) => setState(() => _receiptStatus = status),
                );
              }).toList(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            setState(() {
              _searchTarget = '전체';
              _receiptStatus = '전체';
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
              GoodsFilterOptions(
                searchTarget: _searchTarget,
                receiptStatus: _receiptStatus,
              ),
            );
          },
          child: const Text('적용'),
        ),
      ],
    );
  }
}
