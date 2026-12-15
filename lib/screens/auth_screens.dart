import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../theme/app_theme.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 860;
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Column(
        children: [
          _AuthHeader(
            actionLabel: '회원가입',
            onAction: () => context.go('/signup'),
          ),
          const Divider(height: 1),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: isWide ? 820 : 420),
                  child: Card(
                    clipBehavior: Clip.antiAlias,
                    child: IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (isWide)
                            Expanded(
                              child: Container(
                                color: AppColors.onSurface,
                                padding: const EdgeInsets.all(32),
                                child: const Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      '✦  NEWCHISAN',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                    SizedBox(height: 14),
                                    Text(
                                      '함께하는 시간이\n모이는 곳',
                                      style: TextStyle(
                                        fontSize: 28,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                        height: 1.25,
                                      ),
                                    ),
                                    SizedBox(height: 10),
                                    Text(
                                      '관심 있는 모임을 찾고, 참여 일정을 한곳에서 관리해 보세요.',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: Colors.white70,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.all(32),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Text(
                                    '로그인',
                                    style: TextStyle(
                                      fontSize: 26,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  const Text(
                                    '이메일과 비밀번호를 입력해 주세요.',
                                    style: TextStyle(
                                        color: AppColors.onSurfaceVariant),
                                  ),
                                  const SizedBox(height: 20),
                                  const TextField(
                                    decoration: InputDecoration(
                                      labelText: '이메일',
                                      hintText: 'name@example.com',
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  const TextField(
                                    obscureText: true,
                                    decoration: InputDecoration(
                                      labelText: '비밀번호',
                                      hintText: '비밀번호를 입력해 주세요.',
                                    ),
                                  ),
                                  const SizedBox(height: 20),
                                  FilledButton(
                                    onPressed: () => context.go('/'),
                                    child: const Text('로그인'),
                                  ),
                                  const SizedBox(height: 10),
                                  TextButton(
                                    onPressed: () => context.go('/signup'),
                                    child: const Text('아직 계정이 없나요? 회원가입'),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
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

class SignupScreen extends StatelessWidget {
  const SignupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 860;
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Column(
        children: [
          _AuthHeader(
            actionLabel: '로그인',
            onAction: () => context.go('/login'),
          ),
          const Divider(height: 1),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: isWide ? 820 : 420),
                  child: Card(
                    clipBehavior: Clip.antiAlias,
                    child: IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (isWide)
                            Expanded(
                              child: Container(
                                color: AppColors.secondaryContainer,
                                padding: const EdgeInsets.all(32),
                                child: const Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      '✦  NEWCHISAN',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.onSecondaryContainer,
                                      ),
                                    ),
                                    SizedBox(height: 14),
                                    Text(
                                      '새로운 모임의\n시작',
                                      style: TextStyle(
                                        fontSize: 28,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.onSecondaryContainer,
                                        height: 1.25,
                                      ),
                                    ),
                                    SizedBox(height: 10),
                                    Text(
                                      '계정을 만들고 관심 있는 모임에 참가해 보세요.',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: AppColors.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.all(32),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Text(
                                    '회원가입',
                                    style: TextStyle(
                                      fontSize: 26,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  const Text(
                                    '뉴치산에서 사용할 계정을 만들어 주세요.',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: AppColors.onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(height: 18),
                                  const TextField(
                                    decoration: InputDecoration(
                                      labelText: '닉네임',
                                      hintText: '예: 하늘',
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  const TextField(
                                    decoration: InputDecoration(
                                      labelText: '이메일',
                                      hintText: 'name@example.com',
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  const TextField(
                                    obscureText: true,
                                    decoration: InputDecoration(
                                      labelText: '비밀번호',
                                      hintText: '8자 이상으로 만들어 주세요.',
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  const TextField(
                                    obscureText: true,
                                    decoration: InputDecoration(
                                      labelText: '비밀번호 확인',
                                    ),
                                  ),
                                  const SizedBox(height: 18),
                                  FilledButton(
                                    onPressed: () => context.go('/'),
                                    child: const Text('회원가입'),
                                  ),
                                  const SizedBox(height: 10),
                                  TextButton(
                                    onPressed: () => context.go('/login'),
                                    child: const Text('이미 계정이 있나요? 로그인'),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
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

class _AuthHeader extends StatelessWidget {
  const _AuthHeader({required this.actionLabel, required this.onAction});

  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 768;
    return Container(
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
              ],
            ),
          ),
          const SizedBox(width: 18),
          TextButton.icon(
            onPressed: () => context.go('/'),
            icon: const Icon(Icons.calendar_month_outlined, size: 16),
            label: const Text('캘린더'),
            style:
                TextButton.styleFrom(foregroundColor: AppColors.primaryStrong),
          ),
          const Spacer(),
          OutlinedButton(
            onPressed: onAction,
            child: Text(actionLabel),
          ),
        ],
      ),
    );
  }
}
