import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

class AppShell extends ConsumerWidget {
  const AppShell({
    super.key,
    required this.location,
    required this.child,
  });

  final String location;
  final Widget child;

  int _selectedIndex(UserRole role) {
    if (location.startsWith('/goods')) return 1;
    if (location.startsWith('/temp-use')) return 2;
    if (location.startsWith('/me')) return 3;
    if (location.startsWith('/reservations/new') && role != UserRole.general) {
      return 4;
    }
    return 0;
  }

  void _onNavigate(BuildContext context, int index, UserRole role) {
    switch (index) {
      case 0:
        context.go('/');
      case 1:
        context.go('/goods');
      case 2:
        context.go('/temp-use');
      case 3:
        context.go('/me');
      case 4:
        if (role != UserRole.general) {
          context.go('/reservations/new');
        }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(roleProvider);
    final width = MediaQuery.sizeOf(context).width;
    final isDesktopOrTablet = width >= 768;
    final selectedIndex = _selectedIndex(role);

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Column(
        children: [
          _ServiceHeader(isCompact: !isDesktopOrTablet, role: role),
          const Divider(height: 1),
          Expanded(
            child: isDesktopOrTablet
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _LeftNavigationRail(
                        selectedIndex: selectedIndex,
                        role: role,
                        onSelect: (i) => _onNavigate(context, i, role),
                      ),
                      Expanded(child: child),
                    ],
                  )
                : child,
          ),
        ],
      ),
      bottomNavigationBar: isDesktopOrTablet
          ? null
          : NavigationBar(
              selectedIndex: selectedIndex,
              backgroundColor: AppColors.surfaceContainer,
              indicatorColor: AppColors.secondaryContainer,
              onDestinationSelected: (i) => _onNavigate(context, i, role),
              destinations: [
                const NavigationDestination(
                  icon: Icon(Icons.calendar_month_outlined),
                  selectedIcon: Icon(Icons.calendar_month),
                  label: '일정',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.assignment_outlined),
                  selectedIcon: Icon(Icons.assignment),
                  label: '굿즈대장',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.schedule_outlined),
                  selectedIcon: Icon(Icons.schedule),
                  label: '임시 사용',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.account_circle_outlined),
                  selectedIcon: Icon(Icons.account_circle),
                  label: '마이페이지',
                ),
                if (role != UserRole.general)
                  const NavigationDestination(
                    icon: Icon(Icons.add_circle_outline),
                    selectedIcon: Icon(Icons.add_circle),
                    label: '새 예약',
                  ),
              ],
            ),
    );
  }
}

class _ServiceHeader extends ConsumerWidget {
  const _ServiceHeader({required this.isCompact, required this.role});

  final bool isCompact;
  final UserRole role;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      height: isCompact ? 56 : 71,
      color: AppColors.surface,
      padding: EdgeInsets.symmetric(horizontal: isCompact ? 16 : 52),
      child: Row(
        children: [
          InkWell(
            onTap: () => context.go('/'),
            borderRadius: BorderRadius.circular(12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: isCompact ? 6 : 8,
                    vertical: isCompact ? 2 : 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '✦',
                    style: TextStyle(
                      color: AppColors.onPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: isCompact ? 19 : 22,
                      height: 1.3,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  '뉴치산',
                  style: TextStyle(
                    color: AppColors.onSurface,
                    fontWeight: FontWeight.w700,
                    fontSize: isCompact ? 20 : 23,
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          PopupMenuButton<String>(
            tooltip: '등급 전환 및 메뉴',
            onSelected: (value) {
              switch (value) {
                case 'role_membership':
                  ref.read(roleProvider.notifier).setRole(UserRole.membership);
                case 'role_general':
                  ref.read(roleProvider.notifier).setRole(UserRole.general);
                case 'role_admin':
                  ref.read(roleProvider.notifier).setRole(UserRole.admin);
                case 'admin':
                  context.go('/admin');
                case 'login':
                  context.go('/login');
                case 'signup':
                  context.go('/signup');
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                enabled: false,
                child: Text('미리보기 등급 전환', style: TextStyle(fontSize: 12)),
              ),
              const PopupMenuItem(
                value: 'role_membership',
                child: Text('멤버십 회원으로 보기'),
              ),
              const PopupMenuItem(
                value: 'role_general',
                child: Text('일반 회원으로 보기'),
              ),
              const PopupMenuItem(
                value: 'role_admin',
                child: Text('운영자로 보기'),
              ),
              const PopupMenuDivider(),
              if (role == UserRole.admin)
                const PopupMenuItem(
                  value: 'admin',
                  child: Text('운영자 페이지 (/admin)'),
                ),
              const PopupMenuItem(
                value: 'login',
                child: Text('로그인 (/login)'),
              ),
              const PopupMenuItem(
                value: 'signup',
                child: Text('회원가입 (/signup)'),
              ),
            ],
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.secondaryContainer,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    role.label,
                    style: const TextStyle(
                      color: AppColors.onSecondaryContainer,
                      fontWeight: FontWeight.w700,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(width: 2),
                  const Icon(
                    Icons.arrow_drop_down,
                    size: 16,
                    color: AppColors.onSecondaryContainer,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LeftNavigationRail extends StatelessWidget {
  const _LeftNavigationRail({
    required this.selectedIndex,
    required this.role,
    required this.onSelect,
  });

  final int selectedIndex;
  final UserRole role;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 80,
      decoration: const BoxDecoration(
        color: AppColors.surfaceContainer,
        border: Border(right: BorderSide(color: AppColors.outlineVariant)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 18),
      child: Column(
        children: [
          _RailItem(
            icon: Icons.calendar_month,
            label: '일정',
            selected: selectedIndex == 0,
            onTap: () => onSelect(0),
          ),
          const SizedBox(height: 5),
          _RailItem(
            icon: Icons.assignment_outlined,
            label: '굿즈대장',
            selected: selectedIndex == 1,
            onTap: () => onSelect(1),
          ),
          const SizedBox(height: 5),
          _RailItem(
            icon: Icons.schedule_outlined,
            label: '임시 사용',
            selected: selectedIndex == 2,
            onTap: () => onSelect(2),
          ),
          const SizedBox(height: 5),
          _RailItem(
            icon: Icons.account_circle_outlined,
            label: '마이페이지',
            selected: selectedIndex == 3,
            onTap: () => onSelect(3),
          ),
          if (role != UserRole.general) ...[
            const SizedBox(height: 5),
            _RailItem(
              icon: Icons.add,
              label: '새 예약',
              selected: selectedIndex == 4,
              onTap: () => onSelect(4),
            ),
          ],
          const Spacer(),
          if (role == UserRole.admin)
            _RailItem(
              icon: Icons.admin_panel_settings_outlined,
              label: '운영자',
              selected: false,
              onTap: () => context.go('/admin'),
            ),
        ],
      ),
    );
  }
}

class _RailItem extends StatelessWidget {
  const _RailItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 32,
              decoration: BoxDecoration(
                color: selected
                    ? AppColors.secondaryContainer
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(
                icon,
                size: 22,
                color: selected
                    ? AppColors.onSecondaryContainer
                    : AppColors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: selected
                    ? AppColors.onSecondaryContainer
                    : AppColors.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
