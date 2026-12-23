import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

class AdminScreen extends ConsumerStatefulWidget {
  const AdminScreen({super.key});

  @override
  ConsumerState<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends ConsumerState<AdminScreen> {
  int _tab = 0;
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) {
        ref.read(membersProvider.notifier).refreshFromApi();
      }
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final members = ref.watch(membersProvider);
    final reservations = ref.watch(reservationsProvider);
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 900;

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
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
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
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                ),
                const SizedBox(width: 18),
                const Text(
                  '운영 콘솔',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryStrong,
                  ),
                ),
                const Spacer(),
                OutlinedButton(
                  onPressed: () => context.go('/'),
                  child: const Text('서비스로 돌아가기'),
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
                          child: _tab == 0
                              ? _buildMembersTab(members)
                              : _tab == 1
                                  ? _buildReservationsTab(reservations)
                                  : _buildParticipantsTab(reservations),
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
    final filtered = members.where((m) {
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
        const SizedBox(height: 14),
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
          return ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(m.name,
                style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text(m.email),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Chip(label: Text(m.role.label)),
                if (m.role != UserRole.admin) ...[
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: () {
                      ref
                          .read(membersProvider.notifier)
                          .toggleMembershipAsync(m.id);
                    },
                    child: Text(
                      m.role == UserRole.membership ? '멤버십 해제' : '멤버십 부여',
                      style: const TextStyle(
                        color: AppColors.primaryStrong,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildReservationsTab(List<Reservation> reservations) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '전체 예약 관리',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        ...reservations.map((r) {
          return ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(r.title,
                style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text('${r.dateLabel} · 참가 ${r.participants.length}명'),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextButton(
                  onPressed: () =>
                      context.go('/reservations/new?edit=${r.id}'),
                  child: const Text('편집',
                      style: TextStyle(color: AppColors.primaryStrong)),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline,
                      color: AppColors.primaryStrong),
                  onPressed: () {
                    ref
                        .read(reservationsProvider.notifier)
                        .deleteReservationAsync(r.id);
                  },
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildParticipantsTab(List<Reservation> reservations) {
    final rows = reservations
        .expand((r) => r.participants.map((p) => (r.title, p)))
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '참가 신청 현황',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        ...rows.map((entry) {
          final (title, p) = entry;
          return ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(p.name,
                style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text(
              p.isGuest ? '$title · 게스트 (초대: ${p.invitedBy ?? '-'})' : title,
            ),
          );
        }),
      ],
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
