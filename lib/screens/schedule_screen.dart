import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/reservation_detail_panel.dart';

class ScheduleScreen extends ConsumerWidget {
  const ScheduleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(roleProvider);
    final reservations = ref.watch(reservationsProvider);
    final selectedId = ref.watch(selectedReservationIdProvider);
    final width = MediaQuery.sizeOf(context).width;
    final isSplit = width >= 1024;
    final isCompact = width < 768;

    final selected = reservations.isEmpty
        ? null
        : reservations.firstWhere(
            (r) => r.id == selectedId,
            orElse: () => reservations.first,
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
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '예약이 등록된 일정만 표시돼요.',
                            style: TextStyle(
                              fontSize: isCompact ? 12 : 14,
                              color: AppColors.textSecondary,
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
                      color: AppColors.surfaceCard,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: AppColors.border),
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
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const Spacer(),
                              const Text(
                                '일정순',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Divider(height: 1),
                        Expanded(
                          child: ListView.separated(
                            itemCount: reservations.length,
                            separatorBuilder: (_, _) =>
                                const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final item = reservations[index];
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
                                        ? AppColors.softIndigo
                                            .withValues(alpha: 0.55)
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
                                              item.dateLabel,
                                              style: TextStyle(
                                                fontSize: isCompact ? 11 : 12,
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.primary,
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              item.title,
                                              style: TextStyle(
                                                fontSize: isCompact ? 16 : 18,
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.textPrimary,
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              item.description,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: isCompact ? 11 : 12,
                                                color: AppColors.textSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Container(
                                        width: isCompact ? 55 : 112,
                                        height: isCompact ? 54 : 88,
                                        decoration: BoxDecoration(
                                          color: item.accentColor
                                              .withValues(alpha: 0.12),
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        child: Icon(
                                          item.icon,
                                          color: item.accentColor,
                                          size: isCompact ? 24 : 32,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      const Icon(
                                        Icons.chevron_right,
                                        size: 18,
                                        color: AppColors.textSecondary,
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
              width: width > 1400 ? 560 : 440,
              child: ReservationDetailPanel(reservation: selected),
            ),
          ],
        ],
      ),
    );
  }
}
