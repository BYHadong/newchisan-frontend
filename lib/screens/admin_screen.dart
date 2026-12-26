import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/api_client.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/recruitment_status_badge.dart';
import '../widgets/responsive_dialog.dart';
import '../widgets/web_dialog_helper.dart';
import 'notice_screen.dart';

class AdminScreen extends ConsumerStatefulWidget {
  const AdminScreen({super.key, this.initialTab});

  final String? initialTab;

  @override
  ConsumerState<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends ConsumerState<AdminScreen> {
  static const _roleTargetFilters = ['전체', '주최자', '참가자', '게스트'];
  static const _reservationSortOptions = [
    '일정 임박순',
    '최신 일정순',
    '참가자 많은순',
    '제목순',
  ];
  static const _participantSortOptions = [
    '일정 날짜순',
    '유저 이름순',
    '일정 제목순',
    '구분순(주최자·참가자·게스트)',
  ];

  int _tab = 0;
  final _searchCtrl = TextEditingController();
  final _reservationSearchCtrl = TextEditingController();
  final _participantSearchCtrl = TextEditingController();
  final _noticeSearchCtrl = TextEditingController();
  UserRole? _roleFilter;
  String _reservationRoleFilter = '전체';
  String _reservationSort = '일정 임박순';
  String _participantRoleFilter = '전체';
  String _participantSort = '일정 날짜순';
  NoticeCategory? _noticeCategoryFilter;

  @override
  void initState() {
    super.initState();
    switch (widget.initialTab) {
      case 'reservations':
        _tab = 1;
      case 'participants':
        _tab = 2;
      case 'notices':
        _tab = 3;
      default:
        _tab = 0;
    }
    Future.microtask(() {
      if (mounted) {
        ref.read(membersProvider.notifier).refreshFromApi();
        ref.read(noticesProvider.notifier).refreshFromApi();
      }
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _reservationSearchCtrl.dispose();
    _participantSearchCtrl.dispose();
    _noticeSearchCtrl.dispose();
    super.dispose();
  }

  static List<String> _dateTokens(DateTime dt) {
    final local = dt.toLocal();
    final y = local.year;
    final m = local.month;
    final d = local.day;
    final mm = m.toString().padLeft(2, '0');
    final dd = d.toString().padLeft(2, '0');
    return [
      '$y-$mm-$dd',
      '$y.$mm.$dd',
      '$y/$mm/$dd',
      '$y-$m-$d',
      '$y.$m.$d',
      '$mm-$dd',
      '$mm.$dd',
      '$m.$d',
      '$m-$d',
      '$m월 $d일',
      '$m월$d일',
      '$y년 $m월 $d일',
    ];
  }

  static bool _matchesDateQuery(Reservation r, String queryLower) {
    if (queryLower.isEmpty) return true;
    if (r.scheduleDateLabel.toLowerCase().contains(queryLower) ||
        r.fullScheduleDateTimeLabel.toLowerCase().contains(queryLower) ||
        r.dateLabel.toLowerCase().contains(queryLower) ||
        r.fullDateTimeLabel.toLowerCase().contains(queryLower)) {
      return true;
    }
    for (final token in _dateTokens(r.startDate)) {
      if (token.toLowerCase().contains(queryLower)) return true;
    }
    if (r.endDate != null) {
      for (final token in _dateTokens(r.endDate!)) {
        if (token.toLowerCase().contains(queryLower)) return true;
      }
    }
    return false;
  }

  static String _participantCategory(Participant p) {
    if (p.isHost) return '주최자';
    if (p.isGuest) return '게스트';
    return '참가자';
  }

  static int _participantRoleRank(Participant p) {
    if (p.isHost) return 0;
    if (!p.isGuest) return 1;
    return 2;
  }

  static String _participantRoleTagLabel(Participant p) {
    if (p.isHost) return '[주최자]';
    if (p.isGuest) return '[게스트 · 초대: ${p.invitedBy ?? '-'}]';
    return '[참가자]';
  }

  static String _resolveHostDisplay(Reservation r) {
    final trimmed = r.hostName.trim();
    if (trimmed.isNotEmpty) return trimmed;
    final hostP = r.participants.where((p) => p.isHost).toList();
    if (hostP.isNotEmpty && hostP.first.name.trim().isNotEmpty) {
      return hostP.first.name.trim();
    }
    return '-';
  }

  @override
  Widget build(BuildContext context) {
    final members = ref.watch(membersProvider);
    final reservations = ref.watch(reservationsProvider);
    final notices = ref.watch(noticesProvider);
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 900;
    final isCompact = width < 480;

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Column(
        children: [
          Container(
            height: 71,
            color: AppColors.surface,
            padding: EdgeInsets.symmetric(
              horizontal: isWide ? 52 : (isCompact ? 12 : 16),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: InkWell(
                      onTap: () => context.go('/'),
                      borderRadius: BorderRadius.circular(10),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '뉴치산 통합 관리 사이트',
                                maxLines: 1,
                                softWrap: false,
                                style: TextStyle(
                                  fontSize: isWide ? 21 : (isCompact ? 15 : 18),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              if (!isCompact) ...[
                                const SizedBox(width: 12),
                                const Text(
                                  '운영 콘솔',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primaryStrong,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: () => context.go('/'),
                  style: isCompact
                      ? OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          minimumSize: const Size(0, 36),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        )
                      : null,
                  child: Text(isCompact ? '돌아가기' : '서비스로 돌아가기'),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: isWide ? 72 : 16,
                vertical: 28,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'DJANGO ADMINISTRATION',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1,
                      color: AppColors.primaryStrong,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    '운영자 페이지',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    '회원 등급을 관리하고 전체 예약을 확인하세요.',
                    style: TextStyle(color: AppColors.onSurfaceVariant),
                  ),
                  const SizedBox(height: 22),
                  if (!isWide) ...[
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ChoiceChip(
                          label: const Text('회원'),
                          selected: _tab == 0,
                          selectedColor: AppColors.secondaryContainer,
                          onSelected: (_) => setState(() => _tab = 0),
                        ),
                        ChoiceChip(
                          label: const Text('예약'),
                          selected: _tab == 1,
                          selectedColor: AppColors.secondaryContainer,
                          onSelected: (_) => setState(() => _tab = 1),
                        ),
                        ChoiceChip(
                          label: const Text('참가 신청'),
                          selected: _tab == 2,
                          selectedColor: AppColors.secondaryContainer,
                          onSelected: (_) => setState(() => _tab = 2),
                        ),
                        ChoiceChip(
                          label: const Text('공지사항'),
                          selected: _tab == 3,
                          selectedColor: AppColors.secondaryContainer,
                          onSelected: (_) => setState(() => _tab = 3),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                  ],
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (isWide) ...[
                        Container(
                          width: 210,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.onSurface,
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                '뉴치산 관리',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 10),
                              _AdminNavItem(
                                label: '회원',
                                active: _tab == 0,
                                onTap: () => setState(() => _tab = 0),
                              ),
                              _AdminNavItem(
                                label: '예약',
                                active: _tab == 1,
                                onTap: () => setState(() => _tab = 1),
                              ),
                              _AdminNavItem(
                                label: '참가 신청',
                                active: _tab == 2,
                                onTap: () => setState(() => _tab = 2),
                              ),
                              _AdminNavItem(
                                label: '공지사항',
                                active: _tab == 3,
                                onTap: () => setState(() => _tab = 3),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 20),
                      ],
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceLowest,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: AppColors.outlineVariant),
                          ),
                          child: switch (_tab) {
                            0 => _buildMembersTab(members),
                            1 => _buildReservationsTab(reservations),
                            2 => _buildParticipantsTab(reservations),
                            _ => _buildNoticesTab(notices),
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMembersTab(List<MemberRecord> members) {
    final q = _searchCtrl.text.trim().toLowerCase();
    final adminCount = members.where((m) => m.role == UserRole.admin).length;
    final membershipCount =
        members.where((m) => m.role == UserRole.membership).length;
    final generalCount =
        members.where((m) => m.role == UserRole.general).length;

    final filtered = members.where((m) {
      if (_roleFilter != null && m.role != _roleFilter) return false;
      if (q.isEmpty) return true;
      return m.name.toLowerCase().contains(q) ||
          m.email.toLowerCase().contains(q);
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              '회원 관리',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.secondaryContainer,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '회원 ${filtered.length}명',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.onSecondaryContainer,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            ChoiceChip(
              label: Text('전체 ${members.length}'),
              selected: _roleFilter == null,
              onSelected: (_) => setState(() => _roleFilter = null),
            ),
            ChoiceChip(
              label: Text('운영자 $adminCount'),
              selected: _roleFilter == UserRole.admin,
              onSelected: (_) => setState(() => _roleFilter = UserRole.admin),
            ),
            ChoiceChip(
              label: Text('멤버십 $membershipCount'),
              selected: _roleFilter == UserRole.membership,
              selectedColor: AppColors.secondaryContainer,
              onSelected: (_) =>
                  setState(() => _roleFilter = UserRole.membership),
            ),
            ChoiceChip(
              label: Text('일반 $generalCount'),
              selected: _roleFilter == UserRole.general,
              onSelected: (_) => setState(() => _roleFilter = UserRole.general),
            ),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _searchCtrl,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            hintText: '이름 또는 이메일로 검색',
            prefixIcon: Icon(Icons.search),
          ),
        ),
        const SizedBox(height: 16),
        ...filtered.map((m) {
          final isMembership = m.role == UserRole.membership;
          final isAdmin = m.role == UserRole.admin;
          final rowColor = isMembership
              ? AppColors.secondaryContainer.withValues(alpha: 0.55)
              : (isAdmin ? AppColors.surfaceContainerHigh : Colors.transparent);
          return Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Material(
              color: rowColor,
              borderRadius: BorderRadius.circular(12),
              clipBehavior: Clip.antiAlias,
              child: Container(
                decoration: isMembership
                    ? const BoxDecoration(
                        border: Border(
                          left: BorderSide(
                            color: AppColors.primaryStrong,
                            width: 4,
                          ),
                        ),
                      )
                    : null,
                child: ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  leading: CircleAvatar(
                    backgroundColor: isMembership
                        ? AppColors.primaryStrong
                        : (isAdmin
                            ? AppColors.onSurface
                            : AppColors.surfaceContainerHigh),
                    child: Text(
                      m.name.isNotEmpty ? m.name[0] : '?',
                      style: TextStyle(
                        color: (isMembership || isAdmin)
                            ? Colors.white
                            : AppColors.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  title: Text(m.name,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(m.email),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _RoleBadge(role: m.role),
                      if (!isAdmin) ...[
                        const SizedBox(width: 10),
                        if (isMembership)
                          OutlinedButton(
                            onPressed: () {
                              ref
                                  .read(membersProvider.notifier)
                                  .toggleMembershipAsync(m.id);
                            },
                            child: const Text('멤버십 해제'),
                          )
                        else
                          FilledButton(
                            onPressed: () {
                              ref
                                  .read(membersProvider.notifier)
                                  .toggleMembershipAsync(m.id);
                            },
                            child: const Text('멤버십 부여'),
                          ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildReservationsTab(List<Reservation> reservations) {
    final q = _reservationSearchCtrl.text.trim().toLowerCase();

    final filtered = reservations.where((r) {
      final hostName = _resolveHostDisplay(r).toLowerCase();
      final hostParticipants =
          r.participants.where((p) => p.isHost).map((p) => p.name.toLowerCase());
      final memberParticipants = r.participants
          .where((p) => !p.isHost && !p.isGuest)
          .map((p) => p.name.toLowerCase())
          .toList();
      final guestParticipants = r.participants
          .where((p) => !p.isHost && p.isGuest)
          .map((p) => p.name.toLowerCase())
          .toList();

      if (_reservationRoleFilter == '주최자') {
        final hasHost = hostName != '-' || hostParticipants.isNotEmpty;
        if (!hasHost) return false;
        if (q.isEmpty) return true;
        return hostName.contains(q) ||
            hostParticipants.any((n) => n.contains(q)) ||
            r.title.toLowerCase().contains(q) ||
            _matchesDateQuery(r, q);
      }
      if (_reservationRoleFilter == '참가자') {
        if (memberParticipants.isEmpty) return false;
        if (q.isEmpty) return true;
        return memberParticipants.any((n) => n.contains(q)) ||
            r.title.toLowerCase().contains(q) ||
            _matchesDateQuery(r, q);
      }
      if (_reservationRoleFilter == '게스트') {
        if (guestParticipants.isEmpty) return false;
        if (q.isEmpty) return true;
        return guestParticipants.any((n) => n.contains(q)) ||
            r.title.toLowerCase().contains(q) ||
            _matchesDateQuery(r, q);
      }

      if (q.isEmpty) return true;
      return r.title.toLowerCase().contains(q) ||
          _matchesDateQuery(r, q) ||
          hostName.contains(q) ||
          r.participants.any((p) => p.name.toLowerCase().contains(q));
    }).toList();

    filtered.sort((a, b) {
      return switch (_reservationSort) {
        '최신 일정순' => b.startDate.compareTo(a.startDate),
        '참가자 많은순' => () {
            final cmp = b.participants.length.compareTo(a.participants.length);
            return cmp != 0 ? cmp : a.startDate.compareTo(b.startDate);
          }(),
        '제목순' => a.title.compareTo(b.title),
        _ => a.startDate.compareTo(b.startDate),
      };
    });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              '전체 예약 관리',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.secondaryContainer,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '예약 ${filtered.length}건',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.onSecondaryContainer,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          key: const Key('admin-reservations-search'),
          controller: _reservationSearchCtrl,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: '일정 제목, 주최자/참가자/게스트 이름, 날짜(예: 12월 30일, 2026-12-30)로 검색',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _reservationSearchCtrl.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () {
                      _reservationSearchCtrl.clear();
                      setState(() {});
                    },
                  )
                : null,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ..._roleTargetFilters.map((label) {
              return ChoiceChip(
                label: Text(label),
                selected: _reservationRoleFilter == label,
                selectedColor: AppColors.secondaryContainer,
                onSelected: (_) =>
                    setState(() => _reservationRoleFilter = label),
              );
            }),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainer,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.outlineVariant),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  key: const Key('admin-reservations-sort'),
                  value: _reservationSort,
                  isDense: true,
                  items: _reservationSortOptions
                      .map(
                        (opt) => DropdownMenuItem<String>(
                          value: opt,
                          child: Text(
                            opt,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (next) {
                    if (next != null) {
                      setState(() => _reservationSort = next);
                    }
                  },
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (filtered.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(
              child: Text(
                '조건에 맞는 예약이 없습니다.',
                style: TextStyle(color: AppColors.onSurfaceVariant),
              ),
            ),
          ),
        ...filtered.map((r) {
          final hostDisplay = _resolveHostDisplay(r);
          final memberNames = r.participants
              .where((p) => !p.isHost && !p.isGuest)
              .map((p) => p.name)
              .where((n) => n.trim().isNotEmpty)
              .toList();
          final guestNames = r.participants
              .where((p) => !p.isHost && p.isGuest)
              .map((p) => p.name)
              .where((n) => n.trim().isNotEmpty)
              .toList();

          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Material(
              color: AppColors.surfaceContainer,
              borderRadius: BorderRadius.circular(14),
              clipBehavior: Clip.antiAlias,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          InkWell(
                            onTap: () => context.go('/reservations/${r.id}'),
                            child: Text(
                              r.title,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${r.scheduleDateLabel} · 참가 ${r.participants.length}명',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              RecruitmentStatusBadge(
                                isClosed: r.isClosed,
                                label: r.effectiveStatusLabel,
                                compact: true,
                              ),
                              _UserRoleTagChip(
                                label: '[주최자: $hostDisplay]',
                                category: '주최자',
                              ),
                              if (memberNames.isNotEmpty)
                                _UserRoleTagChip(
                                  label: '[참가자: ${memberNames.join(', ')}]',
                                  category: '참가자',
                                ),
                              if (guestNames.isNotEmpty)
                                _UserRoleTagChip(
                                  label: '[게스트: ${guestNames.join(', ')}]',
                                  category: '게스트',
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextButton(
                          onPressed: () =>
                              context.go('/reservations/new?edit=${r.id}'),
                          child: const Text(
                            '편집',
                            style: TextStyle(color: AppColors.primaryStrong),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.delete_outline,
                            color: AppColors.primaryStrong,
                          ),
                          onPressed: () async {
                            final confirmed = await showWebDialog<bool>(
                              context: context,
                              builder: (ctx) => ResponsiveAlertDialog(
                                maxContentWidth: 420,
                                title: const Text('예약을 삭제할까요?'),
                                content:
                                    const Text('삭제한 예약은 되돌릴 수 없어요.'),
                                actions: [
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.of(ctx).pop(false),
                                    child: const Text('취소'),
                                  ),
                                  FilledButton(
                                    onPressed: () =>
                                        Navigator.of(ctx).pop(true),
                                    child: const Text('삭제하기'),
                                  ),
                                ],
                              ),
                            );
                            if (confirmed != true || !mounted) return;
                            try {
                              await ref
                                  .read(reservationsProvider.notifier)
                                  .deleteReservationAsync(r.id);
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('예약을 삭제했어요.'),
                                  ),
                                );
                              }
                            } on ApiException catch (e) {
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(e.message)),
                                );
                              }
                            } catch (_) {
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('예약을 삭제하지 못했습니다.'),
                                  ),
                                );
                              }
                            }
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildParticipantsTab(List<Reservation> reservations) {
    final q = _participantSearchCtrl.text.trim().toLowerCase();
    final allRows = reservations
        .expand((r) => r.participants.map((p) => (reservation: r, participant: p)))
        .toList();

    final filtered = allRows.where((entry) {
      final r = entry.reservation;
      final p = entry.participant;
      final cat = _participantCategory(p);
      if (_participantRoleFilter != '전체' && cat != _participantRoleFilter) {
        return false;
      }
      if (q.isEmpty) return true;
      return p.name.toLowerCase().contains(q) ||
          (p.invitedBy ?? '').toLowerCase().contains(q) ||
          r.title.toLowerCase().contains(q) ||
          _matchesDateQuery(r, q);
    }).toList();

    filtered.sort((a, b) {
      return switch (_participantSort) {
        '유저 이름순' => () {
            final cmp = a.participant.name.compareTo(b.participant.name);
            return cmp != 0
                ? cmp
                : a.reservation.startDate.compareTo(b.reservation.startDate);
          }(),
        '일정 제목순' => () {
            final cmp = a.reservation.title.compareTo(b.reservation.title);
            return cmp != 0
                ? cmp
                : a.participant.name.compareTo(b.participant.name);
          }(),
        '구분순(주최자·참가자·게스트)' => () {
            final cmp = _participantRoleRank(a.participant)
                .compareTo(_participantRoleRank(b.participant));
            if (cmp != 0) return cmp;
            return a.participant.name.compareTo(b.participant.name);
          }(),
        _ => () {
            final cmp =
                a.reservation.startDate.compareTo(b.reservation.startDate);
            if (cmp != 0) return cmp;
            final roleCmp = _participantRoleRank(a.participant)
                .compareTo(_participantRoleRank(b.participant));
            if (roleCmp != 0) return roleCmp;
            return a.participant.name.compareTo(b.participant.name);
          }(),
      };
    });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              '참가 신청 현황',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.secondaryContainer,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '신청 ${filtered.length}건',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.onSecondaryContainer,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          key: const Key('admin-participants-search'),
          controller: _participantSearchCtrl,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: '유저 이름, 일정 제목, 날짜(예: 12월 30일, 2026-12-30)로 검색',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _participantSearchCtrl.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () {
                      _participantSearchCtrl.clear();
                      setState(() {});
                    },
                  )
                : null,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ..._roleTargetFilters.map((label) {
              return ChoiceChip(
                label: Text(label),
                selected: _participantRoleFilter == label,
                selectedColor: AppColors.secondaryContainer,
                onSelected: (_) =>
                    setState(() => _participantRoleFilter = label),
              );
            }),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainer,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.outlineVariant),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  key: const Key('admin-participants-sort'),
                  value: _participantSort,
                  isDense: true,
                  items: _participantSortOptions
                      .map(
                        (opt) => DropdownMenuItem<String>(
                          value: opt,
                          child: Text(
                            opt,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (next) {
                    if (next != null) {
                      setState(() => _participantSort = next);
                    }
                  },
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (filtered.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(
              child: Text(
                '조건에 맞는 참가 신청 내역이 없습니다.',
                style: TextStyle(color: AppColors.onSurfaceVariant),
              ),
            ),
          ),
        ...filtered.map((entry) {
          final r = entry.reservation;
          final p = entry.participant;
          final cat = _participantCategory(p);
          final roleTag = _participantRoleTagLabel(p);

          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Material(
              color: AppColors.surfaceContainer,
              borderRadius: BorderRadius.circular(14),
              clipBehavior: Clip.antiAlias,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          p.name,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.onSurface,
                          ),
                        ),
                        _UserRoleTagChip(
                          label: roleTag,
                          category: cat,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const Text(
                          '참가 일정',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                        Material(
                          color: AppColors.secondaryContainer,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                            side: BorderSide(
                              color: AppColors.primaryStrong
                                  .withValues(alpha: 0.35),
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            key: Key('admin-schedule-chip-${r.id}-${p.id}'),
                            onTap: () => context.go('/reservations/${r.id}'),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.event_note_outlined,
                                    size: 13,
                                    color: AppColors.primaryStrong,
                                  ),
                                  const SizedBox(width: 5),
                                  Flexible(
                                    child: Text(
                                      r.title,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.primaryStrong,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Text(
                          r.scheduleDateLabel,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildNoticesTab(List<NoticeItem> notices) {
    final q = _noticeSearchCtrl.text.trim().toLowerCase();
    final filtered = notices.where((n) {
      if (_noticeCategoryFilter != null && n.category != _noticeCategoryFilter) {
        return false;
      }
      if (q.isEmpty) return true;
      return n.title.toLowerCase().contains(q) ||
          n.content.toLowerCase().contains(q) ||
          n.authorName.toLowerCase().contains(q);
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 10,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  '공지사항 관리',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.secondaryContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '공지 ${filtered.length}건',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.onSecondaryContainer,
                    ),
                  ),
                ),
              ],
            ),
            FilledButton.icon(
              key: const Key('admin-new-notice-btn'),
              onPressed: () async {
                final created = await NoticeEditorDialog.show(context);
                if (created != null && mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('공지사항을 등록했어요.')),
                  );
                }
              },
              icon: const Icon(Icons.add, size: 16),
              label: const Text('새 공지 작성'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          key: const Key('admin-notices-search'),
          controller: _noticeSearchCtrl,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: '제목, 내용, 작성자로 검색',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _noticeSearchCtrl.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () {
                      _noticeSearchCtrl.clear();
                      setState(() {});
                    },
                  )
                : null,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            ChoiceChip(
              label: const Text('전체'),
              selected: _noticeCategoryFilter == null,
              selectedColor: AppColors.secondaryContainer,
              onSelected: (_) => setState(() => _noticeCategoryFilter = null),
            ),
            for (final cat in NoticeCategory.values)
              ChoiceChip(
                label: Text(cat.label),
                selected: _noticeCategoryFilter == cat,
                selectedColor: AppColors.secondaryContainer,
                onSelected: (_) => setState(() => _noticeCategoryFilter = cat),
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (filtered.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(
              child: Text(
                '조건에 맞는 공지사항이 없습니다.',
                style: TextStyle(color: AppColors.onSurfaceVariant),
              ),
            ),
          ),
        ...filtered.map((n) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Material(
              color: n.isPinned
                  ? AppColors.secondaryContainer.withValues(alpha: 0.4)
                  : AppColors.surfaceContainer,
              borderRadius: BorderRadius.circular(14),
              clipBehavior: Clip.antiAlias,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: [
                                  if (n.isPinned)
                                    const NoticeBadgeChip(
                                      label: '중요 고정',
                                      isPinned: true,
                                    ),
                                  NoticeBadgeChip(
                                    label: n.displayCategoryLabel,
                                    category: n.category,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                n.title,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${n.authorName} · ${n.formattedCreatedAt}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: n.isPinned ? '고정 해제' : '상단 고정',
                              icon: Icon(
                                n.isPinned
                                    ? Icons.push_pin
                                    : Icons.push_pin_outlined,
                                color: n.isPinned
                                    ? AppColors.primaryStrong
                                    : AppColors.onSurfaceVariant,
                                size: 20,
                              ),
                              onPressed: () async {
                                try {
                                  await ref
                                      .read(noticesProvider.notifier)
                                      .updateNoticeAsync(
                                        n.id,
                                        isPinned: !n.isPinned,
                                      );
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          !n.isPinned
                                              ? '상단에 고정했어요.'
                                              : '상단 고정을 해제했어요.',
                                        ),
                                      ),
                                    );
                                  }
                                } on ApiException catch (e) {
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text(e.message)),
                                    );
                                  }
                                }
                              },
                            ),
                            IconButton(
                              tooltip: '공지 수정',
                              icon: const Icon(
                                Icons.edit_outlined,
                                color: AppColors.primaryStrong,
                                size: 20,
                              ),
                              onPressed: () async {
                                final updated = await NoticeEditorDialog.show(
                                  context,
                                  initial: n,
                                );
                                if (updated != null && mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('공지사항을 수정했어요.'),
                                    ),
                                  );
                                }
                              },
                            ),
                            IconButton(
                              tooltip: '공지 삭제',
                              icon: Icon(
                                Icons.delete_outline,
                                color: Colors.red.shade700,
                                size: 20,
                              ),
                              onPressed: () async {
                                final confirmed =
                                    await confirmDeleteNotice(context, n);
                                if (!confirmed || !mounted) return;
                                try {
                                  await ref
                                      .read(noticesProvider.notifier)
                                      .deleteNoticeAsync(n.id);
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('공지사항을 삭제했어요.'),
                                      ),
                                    );
                                  }
                                } on ApiException catch (e) {
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text(e.message)),
                                    );
                                  }
                                }
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}

class _UserRoleTagChip extends StatelessWidget {
  const _UserRoleTagChip({
    required this.label,
    required this.category,
  });

  final String label;
  final String category;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (category) {
      '주최자' => (AppColors.primaryStrong, Colors.white),
      '게스트' => (AppColors.tertiaryContainer, AppColors.onTertiaryContainer),
      _ => (AppColors.surfaceContainerHigh, AppColors.onSurface),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}

class _AdminNavItem extends StatelessWidget {
  const _AdminNavItem({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: active ? AppColors.surfaceContainerHigh : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? AppColors.onSurface : Colors.white,
            fontWeight: active ? FontWeight.w700 : FontWeight.w400,
          ),
        ),
      ),
    );
  }
}

class _RoleBadge extends StatelessWidget {
  const _RoleBadge({required this.role});

  final UserRole role;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, border, icon) = switch (role) {
      UserRole.admin => (
          AppColors.onSurface,
          Colors.white,
          null,
          Icons.shield_outlined,
        ),
      UserRole.membership => (
          AppColors.primaryStrong,
          Colors.white,
          null,
          Icons.workspace_premium,
        ),
      UserRole.general => (
          Colors.transparent,
          AppColors.onSurfaceVariant,
          Border.all(color: AppColors.outline),
          Icons.person_outline,
        ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        border: border,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 4),
          Text(
            role.label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}
