import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/reservation_detail_panel.dart';

class ReservationDetailScreen extends ConsumerWidget {
  const ReservationDetailScreen({super.key, required this.reservationId});

  final String reservationId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reservations = ref.watch(reservationsProvider);
    final reservation = reservations.where((r) => r.id == reservationId).isEmpty
        ? (reservations.isEmpty ? null : reservations.first)
        : reservations.firstWhere((r) => r.id == reservationId);

    if (reservation == null) {
      return const Center(child: Text('예약을 찾을 수 없습니다.'));
    }

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextButton.icon(
            onPressed: () => context.go('/'),
            icon: const Icon(Icons.arrow_back, size: 18),
            label: const Text('일정 목록으로'),
            style: TextButton.styleFrom(foregroundColor: AppColors.textPrimary),
          ),
          const SizedBox(height: 8),
          Expanded(child: ReservationDetailPanel(reservation: reservation)),
        ],
      ),
    );
  }
}
