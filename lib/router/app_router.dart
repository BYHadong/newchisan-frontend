import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/api_client.dart';
import '../models/models.dart';
import '../screens/admin_screen.dart';
import '../screens/auth_screens.dart';
import '../screens/goods_ledger_screen.dart';
import '../screens/guest_invite_screen.dart';
import '../screens/my_page_screen.dart';
import '../screens/notice_screen.dart';
import '../screens/reservation_create_screen.dart';
import '../screens/reservation_detail_screen.dart';
import '../screens/schedule_screen.dart';
import '../screens/temp_use_screen.dart';
import '../state/app_state.dart';
import '../widgets/app_shell.dart';

final appRouter = GoRouter(
  initialLocation: '/',
  redirect: (context, state) {
    final container = ProviderScope.containerOf(context, listen: false);
    final user = container.read(currentUserProvider);
    final role = container.read(roleProvider);
    final path = state.uri.path;

    final isPublic = path == '/login' ||
        path == '/signup' ||
        path.startsWith('/invite/');

    if (!user.isLoggedIn) {
      return isPublic ? null : '/login';
    }

    if (path == '/admin' &&
        (role != UserRole.admin ||
            (ApiConfig.requireAuthOnStart && user.role != UserRole.admin))) {
      return '/';
    }

    return null;
  },
  routes: [
    ShellRoute(
      builder: (context, state, child) {
        return AppShell(location: state.uri.path, child: child);
      },
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const ScheduleScreen(),
        ),
        GoRoute(
          path: '/notices',
          builder: (context, state) => const NoticeScreen(),
        ),
        GoRoute(
          path: '/notices/:id',
          builder: (context, state) => NoticeDetailScreen(
            noticeId: state.pathParameters['id'] ?? '',
          ),
        ),
        GoRoute(
          path: '/goods',
          builder: (context, state) => const GoodsLedgerScreen(),
        ),
        GoRoute(
          path: '/goods/new',
          builder: (context, state) => const GoodsCreateScreen(),
        ),
        GoRoute(
          path: '/goods/:id/verify',
          builder: (context, state) => GoodsVerifyScreen(
            goodsId: state.pathParameters['id'] ?? '',
          ),
        ),
        GoRoute(
          path: '/goods/:id/complete',
          builder: (context, state) => GoodsCompleteScreen(
            goodsId: state.pathParameters['id'] ?? '',
          ),
        ),
        GoRoute(
          path: '/temp-use',
          builder: (context, state) => const TempUseListScreen(),
        ),
        GoRoute(
          path: '/temp-use/new',
          builder: (context, state) => TempUseCreateScreen(
            editId: state.uri.queryParameters['edit'],
            initialDate: state.uri.queryParameters['date'],
          ),
        ),
        GoRoute(
          path: '/temp-use/:id/complete',
          builder: (context, state) => TempUseCompleteScreen(
            tempUseId: state.pathParameters['id'] ?? '',
          ),
        ),
        GoRoute(
          path: '/me',
          builder: (context, state) => const MyPageScreen(),
        ),
        GoRoute(
          path: '/reservations/new',
          builder: (context, state) => ReservationCreateScreen(
            editId: state.uri.queryParameters['edit'],
            initialDate: state.uri.queryParameters['date'],
          ),
        ),
        GoRoute(
          path: '/reservations/:id',
          builder: (context, state) => ReservationDetailScreen(
            reservationId: state.pathParameters['id'] ?? '',
          ),
        ),
      ],
    ),
    GoRoute(
      path: '/invite/:token',
      builder: (context, state) => GuestInviteScreen(
        token: state.pathParameters['token'] ?? '',
      ),
    ),
    GoRoute(
      path: '/login',
      builder: (context, state) => const LoginScreen(),
    ),
    GoRoute(
      path: '/signup',
      builder: (context, state) => const SignupScreen(),
    ),
    GoRoute(
      path: '/admin',
      builder: (context, state) => AdminScreen(
        initialTab: state.uri.queryParameters['tab'],
      ),
    ),
  ],
);
