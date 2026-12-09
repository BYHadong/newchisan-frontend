import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

class ReservationCreateScreen extends ConsumerStatefulWidget {
  const ReservationCreateScreen({super.key});

  @override
  ConsumerState<ReservationCreateScreen> createState() =>
      _ReservationCreateScreenState();
}

class _ReservationCreateScreenState
    extends ConsumerState<ReservationCreateScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _dateController = TextEditingController(text: '12월 12일 (토)  ·  18:00');
  final _descController = TextEditingController();
  final _maxController = TextEditingController(text: '10');

  @override
  void dispose() {
    _titleController.dispose();
    _dateController.dispose();
    _descController.dispose();
    _maxController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final role = ref.watch(roleProvider);

    if (role == UserRole.general) {
      return Center(
        child: Card(
          margin: const EdgeInsets.all(24),
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.lock_outline,
                    size: 40, color: AppColors.primary),
                const SizedBox(height: 12),
                const Text(
                  '멤버십 전용 기능입니다',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                const Text(
                  '파티룸 예약 방은 멤버십 회원만 생성할 수 있습니다.\n기존 예약 방에 참가하거나 운영자에게 멤버십 승급을 요청해 주세요.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: () => context.go('/'),
                  child: const Text('다가오는 일정으로 돌아가기'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      '새 예약 만들기',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      '파티룸 모임 일정과 안내 사항을 입력해 주세요.',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 24),
                    TextFormField(
                      controller: _titleController,
                      decoration: const InputDecoration(
                        labelText: '모임 제목',
                        hintText: '예: 연말 보드게임 파티',
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? '제목을 입력해 주세요.' : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _dateController,
                      decoration: const InputDecoration(
                        labelText: '일시',
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? '일시를 입력해 주세요.' : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _descController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: '한 줄 소개 / 공지',
                        hintText: '모임 내용이나 준비물을 적어주세요.',
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _maxController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: '최대 정원',
                      ),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        OutlinedButton(
                          onPressed: () => context.go('/'),
                          child: const Text('취소'),
                        ),
                        const SizedBox(width: 10),
                        FilledButton(
                          onPressed: () {
                            if (!_formKey.currentState!.validate()) return;
                            ref
                                .read(reservationsProvider.notifier)
                                .createReservation(
                                  title: _titleController.text.trim(),
                                  dateLabel: _dateController.text.trim(),
                                  description: _descController.text.trim().isEmpty
                                      ? '함께 즐거운 시간 보내요.'
                                      : _descController.text.trim(),
                                  maxParticipants:
                                      int.tryParse(_maxController.text.trim()) ??
                                          10,
                                  hostName: '김민수',
                                );
                            context.go('/');
                          },
                          child: const Text('예약 등록'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
