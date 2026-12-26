import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/api_client.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'app_image.dart';
import 'image_lightbox.dart';
import 'recruitment_status_badge.dart';
import 'responsive_dialog.dart';
import 'web_dialog_helper.dart';

const inviteExpiryOptions = <(String, String)>[
  ('5m', '5분'),
  ('30m', '30분'),
  ('1h', '1시간'),
  ('7d', '7일'),
  ('30d', '30일'),
];

class ReservationDetailPanel extends ConsumerWidget {
  const ReservationDetailPanel({
    super.key,
    required this.reservation,
  });

  final Reservation reservation;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(roleProvider);
    final currentUser = ref.watch(currentUserProvider);
    final currentMemberName = currentUser.name;
    final isHost =
        (currentUser.id.isNotEmpty && reservation.hostId == currentUser.id) ||
            ((reservation.hostId == null || reservation.hostId!.isEmpty) &&
                currentMemberName.trim().isNotEmpty &&
                reservation.hostName == currentMemberName) ||
            reservation.participants.any(
              (p) =>
                  p.isHost &&
                  ((currentUser.id.isNotEmpty && p.userId == currentUser.id) ||
                      (currentMemberName.trim().isNotEmpty &&
                          p.name == currentMemberName)),
            );
    final isJoined = reservation.participants.any(
      (p) =>
          !p.isGuest &&
          ((currentUser.id.isNotEmpty && p.userId == currentUser.id) ||
              (currentMemberName.trim().isNotEmpty &&
                  p.name == currentMemberName)),
    );
    final canManage = role == UserRole.admin || isHost;

    Future<void> confirmDelete() async {
      final confirmed = await showWebDialog<bool>(
        context: context,
        builder: (ctx) => ResponsiveAlertDialog(
          maxContentWidth: 420,
          title: const Text('예약을 삭제할까요?'),
          content: const Text('삭제한 예약은 되돌릴 수 없어요.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('취소'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('삭제하기'),
            ),
          ],
        ),
      );
      if (confirmed != true || !context.mounted) return;
      try {
        await ref
            .read(reservationsProvider.notifier)
            .deleteReservationAsync(reservation.id);
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('예약을 삭제했어요.')),
        );
        if (GoRouterState.of(context).uri.path.startsWith('/reservations/')) {
          context.go('/');
        }
      } on ApiException catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(e.message)),
          );
        }
      } catch (_) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('예약을 삭제하지 못했습니다.')),
          );
        }
      }
    }

    Future<void> copyInvite() async {
      var selected = '7d';
      final expiresIn = await showWebDialog<String>(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setDialogState) => ResponsiveAlertDialog(
            maxContentWidth: 540,
            title: const Text('게스트 초대 링크'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '링크 유효 기간',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                ResponsiveChipGroup(
                  chips: [
                    for (final opt in inviteExpiryOptions)
                      ChoiceChip(
                        label: Text(opt.$2),
                        selected: selected == opt.$1,
                        selectedColor: AppColors.secondaryContainer,
                        onSelected: (_) =>
                            setDialogState(() => selected = opt.$1),
                      ),
                  ],
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('취소'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(ctx).pop(selected),
                child: const Text('링크 복사'),
              ),
            ],
          ),
        ),
      );
      if (expiresIn == null || !context.mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      try {
        final link = await ref
            .read(reservationsProvider.notifier)
            .createInviteAsync(reservation.id, expiresIn: expiresIn);
        final path = '/invite/${link.token}';
        final fullUrl =
            (Uri.base.scheme == 'http' || Uri.base.scheme == 'https')
                ? '${Uri.base.origin}$path'
                : path;
        unawaited(Clipboard.setData(ClipboardData(text: fullUrl)));
        messenger.hideCurrentSnackBar();
        final controller = messenger.showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 5),
            content: Text('게스트 초대 링크가 복사되었습니다: $fullUrl'),
            action: SnackBarAction(
              label: '열기',
              onPressed: () {
                if (context.mounted) context.go(path);
              },
            ),
          ),
        );
        final timer = Timer(const Duration(seconds: 5), controller.close);
        controller.closed.whenComplete(timer.cancel);
      } on ApiException catch (e) {
        messenger.showSnackBar(SnackBar(content: Text(e.message)));
      } catch (_) {
        messenger.showSnackBar(
          const SnackBar(content: Text('초대 링크를 만들지 못했습니다.')),
        );
      }
    }

    Future<void> toggleJoin() async {
      var name = currentUser.name;
      if (name.trim().isEmpty) {
        await ref.read(currentUserProvider.notifier).refreshMeAsync();
        name = ref.read(currentUserProvider).name;
      }
      try {
        await ref.read(reservationsProvider.notifier).toggleJoinAsync(
              reservationId: reservation.id,
              userName: name,
              userRole: role,
              userId: ref.read(currentUserProvider).id,
            );
      } on ApiException catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(e.message)));
        }
      } catch (_) {}
    }

    Future<void> removeGuest(Participant p) async {
      try {
        await ref
            .read(reservationsProvider.notifier)
            .removeParticipantAsync(reservation.id, p.id);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('${p.name} 게스트 등록을 취소했어요.')),
          );
        }
      } on ApiException catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(e.message)));
        }
      } catch (_) {}
    }

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceLowest,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            child: Row(
              children: [
                const Text(
                  '예약 상세',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                const Spacer(),
                RecruitmentStatusBadge(
                  isClosed: reservation.isClosed,
                  label: reservation.effectiveStatusLabel,
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GestureDetector(
                    onTap: reservation.imageAsset.trim().isEmpty
                        ? null
                        : () => ImageLightbox.show(
                              context,
                              images: [reservation.imageAsset],
                            ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: AppImage(
                        source: reservation.imageAsset,
                        height: 220,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    reservation.fullScheduleDateTimeLabel,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryStrong,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          reservation.title,
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                            color: AppColors.onSurface,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainerHigh,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.group_outlined,
                              size: 16,
                              color: AppColors.onSecondaryContainer,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '참가인원 ${reservation.participants.length}명',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.onSecondaryContainer,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    reservation.description,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.onSurfaceVariant,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '공지사항',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          reservation.notice.trim().isEmpty
                              ? '등록된 공지사항이 없습니다.'
                              : reservation.notice,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.onSurfaceVariant,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Divider(height: 1),
                  const SizedBox(height: 8),
                  const Text(
                    '참가자',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  ...List.generate(reservation.participants.length, (idx) {
                    final p = reservation.participants[idx];
                    final numLabel = (idx + 1).toString().padLeft(2, '0');
                    final badgeBg = switch (p.role) {
                      ParticipantRole.membership =>
                        AppColors.surfaceContainerHigh,
                      ParticipantRole.general => AppColors.surfaceContainer,
                      ParticipantRole.guest => AppColors.tertiaryContainer,
                    };
                    final badgeFg = switch (p.role) {
                      ParticipantRole.membership =>
                        AppColors.onSecondaryContainer,
                      ParticipantRole.general => AppColors.onSurface,
                      ParticipantRole.guest => AppColors.onTertiaryContainer,
                    };
                    return Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 24,
                                child: Text(
                                  numLabel,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.onSurfaceVariant,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  () {
                                    final shown = p.name.trim().isNotEmpty
                                        ? p.name
                                        : (p.isHost &&
                                                reservation.hostName
                                                    .trim()
                                                    .isNotEmpty
                                            ? reservation.hostName
                                            : '이름 없음');
                                    return p.isHost
                                        ? '$shown  ·  주최자'
                                        : shown;
                                  }(),
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.onSurface,
                                  ),
                                ),
                              ),
                              if (p.isGuest &&
                                  (canManage ||
                                      (p.invitedBy != null &&
                                          p.invitedBy == currentMemberName)))
                                IconButton(
                                  tooltip: '게스트 등록 취소',
                                  visualDensity: VisualDensity.compact,
                                  iconSize: 18,
                                  onPressed: () => removeGuest(p),
                                  icon: const Icon(Icons.person_remove_outlined),
                                ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: badgeBg,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  p.role.label,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: badgeFg,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (idx < reservation.participants.length - 1)
                          const Divider(height: 1),
                      ],
                    );
                  }),
                ],
              ),
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (reservation.isClosed) ...[
                  Container(
                    key: const Key('detail-recruitment-closed-banner'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.recruitmentClosedSoftBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.recruitmentClosedBorder,
                        width: 1.4,
                      ),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.lock_rounded,
                          size: 17,
                          color: AppColors.recruitmentClosedFill,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '현재 모집이 마감된 일정입니다',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.recruitmentClosedText,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                TextButton.icon(
                  onPressed: (role == UserRole.membership ||
                          role == UserRole.admin ||
                          isJoined)
                      ? copyInvite
                      : null,
                  icon: const Icon(Icons.link, size: 18),
                  label: const Text(
                    '게스트 초대 링크 복사',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primaryStrong,
                  ),
                ),
                if (!isHost) ...[
                  const SizedBox(height: 6),
                  Builder(
                    builder: (context) {
                      final isClosedForUser =
                          reservation.isClosed && !isJoined;
                      return FilledButton(
                        onPressed: isClosedForUser ? null : toggleJoin,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                          backgroundColor: isJoined
                              ? AppColors.secondaryContainer
                              : AppColors.primaryStrong,
                          foregroundColor:
                              isJoined ? AppColors.onPrimary : Colors.white,
                          side: isJoined
                              ? const BorderSide(
                                  color: AppColors.primaryStrong,
                                  width: 1.2,
                                )
                              : null,
                          disabledBackgroundColor:
                              AppColors.recruitmentClosedFill,
                          disabledForegroundColor: Colors.white,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              isJoined
                                  ? Icons.person_remove_outlined
                                  : (reservation.isClosed
                                      ? Icons.lock
                                      : Icons.how_to_reg_outlined),
                              size: 17,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              isJoined
                                  ? '참가 취소'
                                  : (reservation.isClosed ? '모집 마감됨' : '참가하기'),
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
                if (canManage) ...[
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    key: const Key('recruitment-toggle-button'),
                    onPressed: () async {
                      try {
                        await ref
                            .read(reservationsProvider.notifier)
                            .setRecruitmentClosedAsync(
                              reservation.id,
                              !reservation.isRecruitmentClosed,
                            );
                      } on ApiException catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context)
                              .showSnackBar(SnackBar(content: Text(e.message)));
                        }
                      } catch (_) {}
                    },
                    style: reservation.isRecruitmentClosed
                        ? OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(46),
                            backgroundColor: AppColors.recruitmentOpenFill,
                            foregroundColor: Colors.white,
                            side: const BorderSide(
                              color: AppColors.recruitmentOpenFill,
                              width: 1.5,
                            ),
                          )
                        : OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(46),
                            backgroundColor: AppColors.recruitmentClosedSoftBg,
                            foregroundColor: AppColors.recruitmentClosedText,
                            side: const BorderSide(
                              color: AppColors.recruitmentClosedBorder,
                              width: 1.5,
                            ),
                          ),
                    icon: Icon(
                      reservation.isRecruitmentClosed
                          ? Icons.lock_open_rounded
                          : Icons.lock_outline,
                      size: 17,
                    ),
                    label: Text(
                      reservation.isRecruitmentClosed ? '모집 재개' : '모집 마감',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () =>
                              context.go('/reservations/new?edit=${reservation.id}'),
                          icon: const Icon(Icons.edit_outlined, size: 16),
                          label: const Text('수정'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: confirmDelete,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.red.shade700,
                          ),
                          icon: const Icon(Icons.delete_outline, size: 16),
                          label: const Text('삭제'),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
