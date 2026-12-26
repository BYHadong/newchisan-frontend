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

  int _selectedIndex() {
    if (location.startsWith('/notices')) return 1;
    if (location.startsWith('/goods')) return 2;
    if (location.startsWith('/temp-use')) return 3;
    if (location.startsWith('/me')) return 4;
    return 0;
  }

  void _onNavigate(BuildContext context, int index) {
    switch (index) {
      case 0:
        context.go('/');
      case 1:
        context.go('/notices');
      case 2:
        context.go('/goods');
      case 3:
        context.go('/temp-use');
      case 4:
        context.go('/me');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(roleProvider);
    final width = MediaQuery.sizeOf(context).width;
    final isDesktopOrTablet = width >= 768;
    final selectedIndex = _selectedIndex();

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
                        onSelect: (i) => _onNavigate(context, i),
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
          : NavigationBarTheme(
              data: NavigationBarThemeData(
                height: 68,
                labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                labelTextStyle: WidgetStateProperty.resolveWith((states) {
                  final isSelected = states.contains(WidgetState.selected);
                  return TextStyle(
                    fontSize: width < 360 ? 10.0 : 11.0,
                    letterSpacing: -0.3,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected
                        ? AppColors.onSurface
                        : AppColors.onSurfaceVariant,
                  );
                }),
              ),
              child: NavigationBar(
                selectedIndex: selectedIndex,
                backgroundColor: AppColors.surfaceContainer,
                indicatorColor: AppColors.secondaryContainer,
                onDestinationSelected: (i) => _onNavigate(context, i),
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.calendar_month_outlined),
                    selectedIcon: Icon(Icons.calendar_month),
                    label: '일정',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.campaign_outlined),
                    selectedIcon: Icon(Icons.campaign),
                    label: '공지사항',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.assignment_outlined),
                    selectedIcon: Icon(Icons.assignment),
                    label: '굿즈대장',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.schedule_outlined),
                    selectedIcon: Icon(Icons.schedule),
                    label: '임시 사용',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.account_circle_outlined),
                    selectedIcon: Icon(Icons.account_circle),
                    label: '마이페이지',
                  ),
                ],
              ),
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
    final width = MediaQuery.sizeOf(context).width;
    final isVeryCompact = width < 360;
    return Container(
      height: isCompact ? 56 : 71,
      color: AppColors.surface,
      padding: EdgeInsets.symmetric(
        horizontal: isCompact ? (isVeryCompact ? 12 : 16) : 52,
      ),
      child: Row(
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: InkWell(
                onTap: () => context.go('/'),
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '뉴치산 통합 관리 사이트',
                      maxLines: 1,
                      softWrap: false,
                      style: TextStyle(
                        color: AppColors.onSurface,
                        fontWeight: FontWeight.w700,
                        fontSize: isCompact ? (isVeryCompact ? 15 : 16) : 21,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          if (role == UserRole.admin) ...[
            OutlinedButton.icon(
              onPressed: () => context.go('/admin'),
              style: isVeryCompact
                  ? OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 6,
                      ),
                      minimumSize: const Size(0, 34),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    )
                  : null,
              icon: const Icon(Icons.admin_panel_settings_outlined, size: 16),
              label: Text(isCompact ? '운영' : '운영 콘솔'),
            ),
            SizedBox(width: isVeryCompact ? 6 : 8),
          ],
          InkWell(
            onTap: () => context.go('/me'),
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.secondaryContainer,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                role.label,
                style: const TextStyle(
                  color: AppColors.onSecondaryContainer,
                  fontWeight: FontWeight.w700,
                  fontSize: 11,
                ),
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
      width: 88,
      decoration: const BoxDecoration(
        color: AppColors.surfaceContainer,
        border: Border(right: BorderSide(color: AppColors.outlineVariant)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 18),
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
            icon: selectedIndex == 1
                ? Icons.campaign
                : Icons.campaign_outlined,
            label: '공지사항',
            selected: selectedIndex == 1,
            onTap: () => onSelect(1),
          ),
          const SizedBox(height: 5),
          _RailItem(
            icon: Icons.assignment_outlined,
            label: '굿즈대장',
            selected: selectedIndex == 2,
            onTap: () => onSelect(2),
          ),
          const SizedBox(height: 5),
          _RailItem(
            icon: Icons.schedule_outlined,
            label: '임시 사용',
            selected: selectedIndex == 3,
            onTap: () => onSelect(3),
          ),
          const SizedBox(height: 5),
          _RailItem(
            icon: Icons.account_circle_outlined,
            label: '마이페이지',
            selected: selectedIndex == 4,
            onTap: () => onSelect(4),
          ),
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
              maxLines: 1,
              softWrap: false,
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
