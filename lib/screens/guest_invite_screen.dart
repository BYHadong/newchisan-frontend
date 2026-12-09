import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

class GuestInviteScreen extends ConsumerStatefulWidget {
  const GuestInviteScreen({super.key, required this.token});

  final String token;

  @override
  ConsumerState<GuestInviteScreen> createState() => _GuestInviteScreenState();
}

class _GuestInviteScreenState extends ConsumerState<GuestInviteScreen> {
  final _nicknameController = TextEditingController();
  bool _submitted = false;
  String _submittedName = '';

  @override
  void dispose() {
    _nicknameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reservations = ref.watch(reservationsProvider);
    final matched = reservations.where((r) => r.inviteToken == widget.token);
    final reservation = matched.isNotEmpty
        ? matched.first
        : (reservations.isNotEmpty ? reservations.first : null);

    return Scaffold(
      backgroundColor: AppColors.bgBase,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: _submitted
                    ? Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            decoration: const BoxDecoration(
                              color: AppColors.statusMintBg,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.check_rounded,
                              color: AppColors.statusMintText,
                              size: 30,
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            '게스트 참가 완료',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '$_submittedName 님, "${reservation?.title ?? '모임'}" 참가 신청이 완료되었습니다.',
                            textAlign: TextAlign.center,
                            style:
                                const TextStyle(color: AppColors.textSecondary),
                          ),
                          const SizedBox(height: 22),
                          FilledButton(
                            onPressed: () => context.go('/'),
                            child: const Text('뉴치산 홈으로 이동'),
                          ),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppColors.primary,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Text(
                                  '✦',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700),
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Text(
                                '뉴치산 게스트 초대',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          if (reservation != null) ...[
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceRail,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    reservation.dateLabel,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    reservation.title,
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    reservation.description,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 20),
                          ],
                          TextField(
                            controller: _nicknameController,
                            decoration: const InputDecoration(
                              labelText: '게스트 닉네임',
                              hintText: '모임에서 사용할 닉네임을 입력해 주세요',
                            ),
                          ),
                          const SizedBox(height: 18),
                          FilledButton(
                            onPressed: () {
                              final nick = _nicknameController.text.trim();
                              if (nick.isEmpty) return;
                              if (reservation != null) {
                                ref
                                    .read(reservationsProvider.notifier)
                                    .addGuest(reservation.inviteToken, nick);
                              }
                              setState(() {
                                _submitted = true;
                                _submittedName = nick;
                              });
                            },
                            child: const Text('참가 신청'),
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
