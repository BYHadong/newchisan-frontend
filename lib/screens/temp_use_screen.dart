import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/api_client.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

class TempUseListScreen extends ConsumerStatefulWidget {
  const TempUseListScreen({super.key});

  @override
  ConsumerState<TempUseListScreen> createState() => _TempUseListScreenState();
}

class _TempUseListScreenState extends ConsumerState<TempUseListScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) {
        ref.read(tempUsesProvider.notifier).refreshFromApi();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final items = ref.watch(tempUsesProvider);
    final upcomingCount = items.where((e) => !e.isCompleted).length;
    final isCompact = MediaQuery.sizeOf(context).width < 768;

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
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.surfaceLowest,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppColors.outlineVariant),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          '임시 사용 ${items.length}건',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.onSurface,
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.tertiaryContainer,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '예정 $upcomingCount건',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.onTertiaryContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Divider(height: 1),
                    if (items.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 32),
                        child: Center(
                          child: Text(
                            '등록된 임시 사용 내역이 없습니다.',
                            style: TextStyle(
                              fontSize: 14,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                    ...List.generate(items.length, (idx) {
                      final item = items[idx];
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
                                          '신청자 ${item.requester} · 등록 ${item.createdAt}',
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
                                      color: item.isCompleted
                                          ? AppColors.surfaceContainerHigh
                                          : AppColors.tertiaryContainer,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      item.isCompleted ? '사용 완료' : '예정',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: item.isCompleted
                                            ? AppColors.onSurfaceVariant
                                            : AppColors.onTertiaryContainer,
                                      ),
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
                          ),
                          if (idx < items.length - 1) const Divider(height: 1),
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
  const TempUseCreateScreen({super.key});

  @override
  ConsumerState<TempUseCreateScreen> createState() =>
      _TempUseCreateScreenState();
}

class _TempUseCreateScreenState extends ConsumerState<TempUseCreateScreen> {
  DateTime _selectedDate =
      ApiConfig.requireAuthOnStart ? DateTime.now() : DateTime(2026, 11, 20);
  TimeOfDay _startTime = const TimeOfDay(hour: 14, minute: 0);
  TimeOfDay _endTime = const TimeOfDay(hour: 16, minute: 0);
  String? _timeError;
  final _purposeCtrl = TextEditingController();

  String _formatTime(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  bool _isValidTimeRange() {
    final startMins = _startTime.hour * 60 + _startTime.minute;
    final endMins = _endTime.hour * 60 + _endTime.minute;
    return endMins > startMins;
  }

  @override
  void dispose() {
    _purposeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isCompact = MediaQuery.sizeOf(context).width < 768;
    const weekdays = ['월', '화', '수', '목', '금', '토', '일'];
    final wd = weekdays[_selectedDate.weekday - 1];
    final dateText =
        '${_selectedDate.year}년 ${_selectedDate.month}월 ${_selectedDate.day}일 ($wd)';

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
                '임시 사용 등록',
                style: TextStyle(
                  fontSize: isCompact ? 26 : 29,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                '파티룸을 잠시 사용할 날짜와 목적만 남겨 주세요.',
                style: TextStyle(color: AppColors.onSurfaceVariant),
              ),
              const SizedBox(height: 22),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '사용 날짜',
                        style: TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 6),
                      InkWell(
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
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 13,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceContainer,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.outline),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  dateText,
                                  style: const TextStyle(fontSize: 14),
                                ),
                              ),
                              const Icon(
                                Icons.calendar_today_outlined,
                                size: 18,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  '시작 시간 (몇 시부터)',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                InkWell(
                                  onTap: () async {
                                    final picked = await showTimePicker(
                                      context: context,
                                      initialTime: _startTime,
                                    );
                                    if (picked != null) {
                                      setState(() {
                                        _startTime = picked;
                                        _timeError = _isValidTimeRange()
                                            ? null
                                            : '종료 시간은 시작 시간보다 늦어야 해요.';
                                      });
                                    }
                                  },
                                  borderRadius: BorderRadius.circular(12),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 13,
                                      vertical: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.surfaceContainer,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: AppColors.outline,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            _formatTime(_startTime),
                                            style:
                                                const TextStyle(fontSize: 14),
                                          ),
                                        ),
                                        const Icon(
                                          Icons.access_time,
                                          size: 18,
                                          color: AppColors.onSurfaceVariant,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  '종료 시간 (몇 시까지)',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                InkWell(
                                  onTap: () async {
                                    final picked = await showTimePicker(
                                      context: context,
                                      initialTime: _endTime,
                                    );
                                    if (picked != null) {
                                      setState(() {
                                        _endTime = picked;
                                        _timeError = _isValidTimeRange()
                                            ? null
                                            : '종료 시간은 시작 시간보다 늦어야 해요.';
                                      });
                                    }
                                  },
                                  borderRadius: BorderRadius.circular(12),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 13,
                                      vertical: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.surfaceContainer,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: AppColors.outline,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            _formatTime(_endTime),
                                            style:
                                                const TextStyle(fontSize: 14),
                                          ),
                                        ),
                                        const Icon(
                                          Icons.access_time,
                                          size: 18,
                                          color: AppColors.onSurfaceVariant,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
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
                            fontSize: 13, fontWeight: FontWeight.w700),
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
                      const Text(
                        '신청자 김서윤 · 등록하면 파티룸 일정에 임시 사용으로 표시돼요.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          OutlinedButton(
                            onPressed: () => context.go('/temp-use'),
                            child: const Text('취소'),
                          ),
                          const SizedBox(width: 10),
                          FilledButton.icon(
                            onPressed: () async {
                              if (!_isValidTimeRange()) {
                                setState(() {
                                  _timeError = '종료 시간은 시작 시간보다 늦어야 해요.';
                                });
                                return;
                              }
                              final purpose = _purposeCtrl.text.trim().isEmpty
                                  ? '굿즈 정리와 포장을 위해 잠시 사용해요.'
                                  : _purposeCtrl.text.trim();
                              final requester =
                                  ref.read(currentUserProvider).name;
                              final id = await ref
                                  .read(tempUsesProvider.notifier)
                                  .createTempUseAsync(
                                    date: _selectedDate,
                                    detailPurpose: purpose,
                                    requester:
                                        requester.isEmpty ? '김서윤' : requester,
                                    startTime: _formatTime(_startTime),
                                    endTime: _formatTime(_endTime),
                                  );
                              if (context.mounted) {
                                context.go('/temp-use/$id/complete');
                              }
                            },
                            icon: const Icon(Icons.add, size: 18),
                            label: const Text('임시 사용 등록하기'),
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
    final found = items.where((e) => e.id == tempUseId);
    final item = found.isNotEmpty
        ? found.first
        : (items.isNotEmpty ? items.first : null);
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
                                        color: AppColors.tertiaryContainer,
                                        borderRadius:
                                            BorderRadius.circular(24),
                                      ),
                                      child: const Icon(
                                        Icons.check,
                                        size: 22,
                                        color: AppColors.onTertiaryContainer,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 9,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.tertiaryContainer,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Text(
                                        '등록 완료',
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
                                '파티룸 임시 사용',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 14),
                              _SummaryRow(
                                  label: '사용 날짜', value: item.fullDateLabel),
                              if (item.timeRangeLabel != null) ...[
                                const SizedBox(height: 9),
                                _SummaryRow(
                                  label: '사용 시간',
                                  value: item.timeRangeLabel!,
                                ),
                              ],
                              const SizedBox(height: 9),
                              _SummaryRow(
                                  label: '사용 목적', value: item.detailPurpose),
                              const SizedBox(height: 9),
                              _SummaryRow(label: '신청자', value: item.requester),
                              const SizedBox(height: 9),
                              _SummaryRow(label: '등록 일자', value: item.createdAt),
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
