import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/app_image.dart';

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
  Reservation? _fetchedReservation;

  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      try {
        final details = await ref
            .read(reservationRepositoryProvider)
            .fetchInviteByToken(widget.token);
        if (details != null && mounted) {
          setState(() => _fetchedReservation = details.reservation);
        }
      } catch (_) {}
    });
  }

  @override
  void dispose() {
    _nicknameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reservations = ref.watch(reservationsProvider);
    final matched = reservations.where((r) => r.inviteToken == widget.token);
    final reservation = _fetchedReservation ??
        (matched.isNotEmpty
            ? matched.first
            : (reservations.isNotEmpty ? reservations.first : null));
    final isWide = MediaQuery.sizeOf(context).width >= 900;

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Column(
        children: [
          Container(
            height: 71,
            color: AppColors.surface,
            padding: EdgeInsets.symmetric(horizontal: isWide ? 52 : 16),
            child: Row(
              children: [
                InkWell(
                  onTap: () => context.go('/'),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          '✦',
                          style: TextStyle(
                            color: AppColors.onPrimary,
                            fontWeight: FontWeight.w700,
                            fontSize: 20,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        '뉴치산',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 18),
                TextButton.icon(
                  onPressed: () => context.go('/'),
                  icon: const Icon(Icons.calendar_month_outlined, size: 16),
                  label: const Text('캘린더'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primaryStrong,
                  ),
                ),
                const Spacer(),
                OutlinedButton(
                  onPressed: () => context.go('/login'),
                  child: const Text('로그인'),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: _submitted
                    ? ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 460),
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(28),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: const BoxDecoration(
                                    color: AppColors.tertiaryContainer,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.check_rounded,
                                    color: AppColors.onTertiaryContainer,
                                    size: 26,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                const Text(
                                  '참가가 완료됐어요!',
                                  style: TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  '$_submittedName 님, 모임에서 만나요.',
                                  style: const TextStyle(
                                    color: AppColors.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 18),
                                if (reservation != null)
                                  Container(
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: AppColors.guestHeroTint,
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: Row(
                                      children: [
                                        ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          child: AppImage(
                                            source: reservation.imageAsset,
                                            width: 68,
                                            height: 68,
                                            fit: BoxFit.cover,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                reservation.title,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: 15,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                reservation.fullDateTimeLabel,
                                                style: const TextStyle(
                                                  fontSize: 11,
                                                  color: AppColors
                                                      .onSurfaceVariant,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                  vertical: 2,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: AppColors
                                                      .tertiaryContainer,
                                                  borderRadius:
                                                      BorderRadius.circular(6),
                                                ),
                                                child: const Text(
                                                  '게스트',
                                                  style: TextStyle(
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.w700,
                                                    color: AppColors
                                                        .onTertiaryContainer,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                const SizedBox(height: 18),
                                SizedBox(
                                  width: double.infinity,
                                  child: OutlinedButton.icon(
                                    onPressed: () => context.go('/'),
                                    icon:
                                        const Icon(Icons.arrow_back, size: 16),
                                    label: const Text('캘린더로 돌아가기'),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    : ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 940),
                        child: Flex(
                          direction: isWide ? Axis.horizontal : Axis.vertical,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              flex: isWide ? 6 : 0,
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(28),
                                decoration: BoxDecoration(
                                  color: AppColors.guestHeroTint,
                                  borderRadius: BorderRadius.circular(24),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.secondaryContainer,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Text(
                                        'GUEST INVITATION',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.onSecondaryContainer,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    const Text(
                                      '모임에 초대받았어요',
                                      style: TextStyle(
                                        fontSize: 28,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    const Text(
                                      '로그인 없이 닉네임만으로 모임에 참가할 수 있어요.',
                                      style: TextStyle(
                                        color: AppColors.onSurfaceVariant,
                                      ),
                                    ),
                                    const SizedBox(height: 20),
                                    if (reservation != null)
                                      Container(
                                        padding: const EdgeInsets.all(16),
                                        decoration: BoxDecoration(
                                          color: AppColors.surfaceLowest,
                                          borderRadius:
                                              BorderRadius.circular(18),
                                          border: Border.all(
                                              color: AppColors.outlineVariant),
                                        ),
                                        child: Row(
                                          children: [
                                            ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              child: AppImage(
                                                source: reservation.imageAsset,
                                                width: 78,
                                                height: 78,
                                                fit: BoxFit.cover,
                                              ),
                                            ),
                                            const SizedBox(width: 14),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    reservation.title,
                                                    style: const TextStyle(
                                                      fontSize: 17,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Text(
                                                    reservation.dateLabel,
                                                    style: const TextStyle(
                                                      fontSize: 12,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: AppColors
                                                          .primaryStrong,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    '주최자 ${reservation.hostName} · 참가인원 ${reservation.participants.length}명',
                                                    style: const TextStyle(
                                                      fontSize: 12,
                                                      color: AppColors
                                                          .onSurfaceVariant,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                            SizedBox(
                              width: isWide ? 24 : 0,
                              height: isWide ? 0 : 20,
                            ),
                            Flexible(
                              flex: isWide ? 4 : 0,
                              child: Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(24),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      const Text(
                                        '게스트로 참가하기',
                                        style: TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      const Text(
                                        '참가자 목록에 표시될 닉네임을 입력해 주세요.',
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: AppColors.onSurfaceVariant,
                                        ),
                                      ),
                                      const SizedBox(height: 16),
                                      const Text(
                                        '닉네임',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      TextField(
                                        controller: _nicknameController,
                                        decoration: const InputDecoration(
                                          hintText: '예: 달빛책방',
                                          helperText:
                                              '다른 참가자에게도 닉네임이 보여요.',
                                        ),
                                      ),
                                      const SizedBox(height: 18),
                                      FilledButton(
                                        onPressed: () async {
                                          final nick =
                                              _nicknameController.text.trim();
                                          if (nick.isEmpty) return;
                                          await ref
                                              .read(reservationsProvider
                                                  .notifier)
                                              .joinAsGuestAsync(
                                                token: widget.token,
                                                nickname: nick,
                                              );
                                          if (!mounted) return;
                                          setState(() {
                                            _submitted = true;
                                            _submittedName = nick;
                                          });
                                        },
                                        child: const Text('게스트로 참가하기'),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
