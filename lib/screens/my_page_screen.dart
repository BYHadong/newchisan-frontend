import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/api_client.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/app_image.dart';
import '../widgets/image_lightbox.dart';

enum _RegisteredGoodsSort {
  latest('최신순'),
  name('이름순'),
  status('상태순');

  const _RegisteredGoodsSort(this.label);
  final String label;
}

class MyPageScreen extends ConsumerStatefulWidget {
  const MyPageScreen({super.key});

  @override
  ConsumerState<MyPageScreen> createState() => _MyPageScreenState();
}

class _MyPageScreenState extends ConsumerState<MyPageScreen> {
  _RegisteredGoodsSort _registeredSort = _RegisteredGoodsSort.latest;

  bool _isHostReservation(Reservation r, AppUser user) {
    if (user.id.isNotEmpty && r.hostId == user.id) return true;
    if ((r.hostId == null || r.hostId!.isEmpty) &&
        user.name.trim().isNotEmpty &&
        r.hostName == user.name) {
      return true;
    }
    return r.participants.any(
      (p) =>
          p.isHost &&
          ((user.id.isNotEmpty && p.userId == user.id) ||
              (user.name.trim().isNotEmpty && p.name == user.name)),
    );
  }

  Widget _reservationTrailing(Reservation r, AppUser user) {
    final isHost = _isHostReservation(r, user);
    final isJoined = r.participants.any(
      (p) =>
          !p.isGuest &&
          ((user.id.isNotEmpty && p.userId == user.id) ||
              (user.name.trim().isNotEmpty && p.name == user.name)),
    );
    if (isHost || !isJoined) return const Icon(Icons.chevron_right);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextButton(
          onPressed: () async {
            try {
              await ref.read(reservationsProvider.notifier).toggleJoinAsync(
                    reservationId: r.id,
                    userName: user.name,
                    userRole: ref.read(roleProvider),
                    userId: user.id,
                  );
            } on ApiException catch (e) {
              if (mounted) {
                ScaffoldMessenger.of(context)
                    .showSnackBar(SnackBar(content: Text(e.message)));
              }
            } catch (_) {}
          },
          child: const Text('참가 취소'),
        ),
        const Icon(Icons.chevron_right),
      ],
    );
  }

  List<GoodsItem> _sortRegisteredGoods(List<GoodsItem> items) {
    final sorted = [...items];
    int compareLatest(GoodsItem a, GoodsItem b) {
      if (a.createdAt != null && b.createdAt != null) {
        final cmp = b.createdAt!.compareTo(a.createdAt!);
        if (cmp != 0) return cmp;
      }
      final dateCmp = b.givenDate.compareTo(a.givenDate);
      if (dateCmp != 0) return dateCmp;
      final aId = int.tryParse(a.id);
      final bId = int.tryParse(b.id);
      if (aId != null && bId != null) return bId.compareTo(aId);
      return b.id.compareTo(a.id);
    }

    switch (_registeredSort) {
      case _RegisteredGoodsSort.latest:
        sorted.sort(compareLatest);
      case _RegisteredGoodsSort.name:
        sorted.sort((a, b) {
          final cmp = a.name.toLowerCase().compareTo(b.name.toLowerCase());
          return cmp != 0 ? cmp : compareLatest(a, b);
        });
      case _RegisteredGoodsSort.status:
        sorted.sort((a, b) {
          if (a.isReceived != b.isReceived) {
            return a.isReceived ? 1 : -1;
          }
          return compareLatest(a, b);
        });
    }
    return sorted;
  }
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) {
        ref.read(reservationsProvider.notifier).refreshFromApi();
        ref.read(goodsProvider.notifier).refreshFromApi();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final role = ref.watch(roleProvider);
    final reservations = ref.watch(reservationsProvider);
    final goods = ref.watch(goodsProvider);
    final cleanUserName = user.name.trim().replaceFirst(RegExp(r'^@+'), '');
    final pendingGoods = goods.where((g) {
      if (g.isReceived) return false;
      return g.isReceiverUser(user.id, cleanUserName);
    }).toList();
    final registeredGoods = _sortRegisteredGoods(
      goods.where((g) {
        if (user.id.isNotEmpty &&
            g.createdById != null &&
            g.createdById!.isNotEmpty) {
          return g.createdById == user.id;
        }
        final cleanGiver = g.giver.trim().replaceFirst(RegExp(r'^@+'), '');
        return cleanUserName.isNotEmpty && cleanGiver == cleanUserName;
      }).toList(),
    );
    final isWide = MediaQuery.sizeOf(context).width >= 900;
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
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'MY PAGE',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1,
                  color: AppColors.primaryStrong,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                '마이페이지',
                style: TextStyle(fontSize: 32, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              const Text(
                '내 등급과 모임 일정, 수령할 굿즈를 한곳에서 관리하세요.',
                style: TextStyle(color: AppColors.onSurfaceVariant),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user.name,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            user.email,
                            style: const TextStyle(
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text(
                          '내 등급',
                          style: TextStyle(
                            fontSize: 10,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 9, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.secondaryContainer,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            role.label,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.onSecondaryContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 14),
                    OutlinedButton.icon(
                      onPressed: () {
                        ref.read(currentUserProvider.notifier).logout();
                        context.go('/login');
                      },
                      icon: const Icon(Icons.logout, size: 16),
                      label: const Text('로그아웃'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: double.infinity,
                        child: Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text(
                                  '수령해야 할 굿즈',
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: pendingGoods.isNotEmpty
                                        ? AppColors.tertiaryContainer
                                        : AppColors.secondaryContainer,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    '${pendingGoods.length}건',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: pendingGoods.isNotEmpty
                                          ? AppColors.onTertiaryContainer
                                          : AppColors.onSecondaryContainer,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            TextButton.icon(
                              onPressed: () => context.go('/goods'),
                              icon: const Icon(
                                Icons.assignment_outlined,
                                size: 16,
                              ),
                              label: const Text('굿즈대장 전체보기'),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (pendingGoods.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 12),
                          child: Text(
                            '수령 대기 중인 굿즈가 없어요.',
                            style: TextStyle(color: AppColors.onSurfaceVariant),
                          ),
                        )
                      else
                        ...pendingGoods.map(
                          (g) => ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: GestureDetector(
                              onTap: g.coverPhoto.trim().isEmpty
                                  ? null
                                  : () => ImageLightbox.show(
                                        context,
                                        images: g.photoAssets,
                                      ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: AppImage(
                                  source: g.coverPhoto,
                                  width: 48,
                                  height: 48,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                            title: Text(
                              g.name,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            subtitle:
                                Text('전달자 ${g.giverHandle} · 전달일 ${g.givenDate}'),
                            trailing: FilledButton.icon(
                              onPressed: () =>
                                  context.go('/goods/${g.id}/verify'),
                              icon: const Icon(
                                Icons.camera_alt_outlined,
                                size: 16,
                              ),
                              label: const Text('수령 인증'),
                            ),
                            onTap: () => context.go('/goods/${g.id}/verify'),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: double.infinity,
                        child: Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text(
                                  '내가 등록한 굿즈',
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.secondaryContainer,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    '${registeredGoods.length}건',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.onSecondaryContainer,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            DropdownButtonHideUnderline(
                              child: DropdownButton<_RegisteredGoodsSort>(
                                value: _registeredSort,
                                isDense: true,
                                items: _RegisteredGoodsSort.values
                                    .map(
                                      (s) => DropdownMenuItem(
                                        value: s,
                                        child: Text(
                                          s.label,
                                          style: const TextStyle(fontSize: 13),
                                        ),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (val) {
                                  if (val != null) {
                                    setState(() => _registeredSort = val);
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (registeredGoods.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 12),
                          child: Text(
                            '아직 등록한 굿즈가 없어요.',
                            style: TextStyle(color: AppColors.onSurfaceVariant),
                          ),
                        )
                      else
                        ...registeredGoods.map(
                          (g) => ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: GestureDetector(
                              onTap: g.coverPhoto.trim().isEmpty
                                  ? null
                                  : () => ImageLightbox.show(
                                        context,
                                        images: g.photoAssets,
                                      ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: AppImage(
                                  source: g.coverPhoto,
                                  width: 48,
                                  height: 48,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                            title: Text(
                              g.name,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            subtitle: Text(
                              '받는 사람 ${g.receiverHandle} · 전달일 ${g.givenDate}',
                            ),
                            trailing: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: g.isReceived
                                    ? AppColors.surfaceContainerHigh
                                    : AppColors.tertiaryContainer,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                g.isReceived ? '수령 완료' : '수령 대기',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: g.isReceived
                                      ? AppColors.onSurfaceVariant
                                      : AppColors.onTertiaryContainer,
                                ),
                              ),
                            ),
                            onTap: () => context.go('/goods'),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Flex(
                direction: isWide ? Axis.horizontal : Axis.vertical,
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Builder(
                      builder: (context) {
                        final myHosted = reservations
                            .where((r) => _isHostReservation(r, user))
                            .toList();
                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Text(
                                      '내가 만든 예약',
                                      style: TextStyle(
                                          fontSize: 17,
                                          fontWeight: FontWeight.w700),
                                    ),
                                    const Spacer(),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: AppColors.secondaryContainer,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        '${myHosted.length}개',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                if (myHosted.isEmpty)
                                  const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 12),
                                    child: Text(
                                      '아직 만든 예약이 없어요.',
                                      style: TextStyle(
                                          color: AppColors.onSurfaceVariant),
                                    ),
                                  )
                                else
                                  ...myHosted.map(
                                    (r) => ListTile(
                                      contentPadding: EdgeInsets.zero,
                                      leading: GestureDetector(
                                        onTap: r.imageAsset.trim().isEmpty
                                            ? null
                                            : () => ImageLightbox.show(
                                                  context,
                                                  images: [r.imageAsset],
                                                ),
                                        child: ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                          child: AppImage(
                                            source: r.imageAsset,
                                            width: 48,
                                            height: 48,
                                            fit: BoxFit.cover,
                                          ),
                                        ),
                                      ),
                                      title: Text(r.title,
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w700)),
                                      subtitle: Text(r.scheduleDateLabel),
                                      trailing: _reservationTrailing(r, user),
                                      onTap: () =>
                                          context.go('/reservations/${r.id}'),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  SizedBox(width: isWide ? 20 : 0, height: isWide ? 0 : 16),
                  Flexible(
                    child: Builder(
                      builder: (context) {
                        final myJoined = reservations
                            .where((r) =>
                                !_isHostReservation(r, user) &&
                                r.participants.any((p) =>
                                    !p.isGuest &&
                                    ((user.id.isNotEmpty &&
                                            p.userId == user.id) ||
                                        (user.name.trim().isNotEmpty &&
                                            p.name == user.name))))
                            .toList();
                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Text(
                                      '참가 신청한 예약',
                                      style: TextStyle(
                                          fontSize: 17,
                                          fontWeight: FontWeight.w700),
                                    ),
                                    const Spacer(),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: AppColors.secondaryContainer,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        '${myJoined.length}개',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                if (myJoined.isEmpty)
                                  const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 12),
                                    child: Text(
                                      '아직 참가 신청한 예약이 없어요.',
                                      style: TextStyle(
                                          color: AppColors.onSurfaceVariant),
                                    ),
                                  )
                                else
                                  ...myJoined.map(
                                    (r) => ListTile(
                                      contentPadding: EdgeInsets.zero,
                                      leading: GestureDetector(
                                        onTap: r.imageAsset.trim().isEmpty
                                            ? null
                                            : () => ImageLightbox.show(
                                                  context,
                                                  images: [r.imageAsset],
                                                ),
                                        child: ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                          child: AppImage(
                                            source: r.imageAsset,
                                            width: 48,
                                            height: 48,
                                            fit: BoxFit.cover,
                                          ),
                                        ),
                                      ),
                                      title: Text(r.title,
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w700)),
                                      subtitle: Text(r.scheduleDateLabel),
                                      trailing: _reservationTrailing(r, user),
                                      onTap: () =>
                                          context.go('/reservations/${r.id}'),
                                    ),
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
            ],
          ),
        ),
      ),
    );
  }
}
