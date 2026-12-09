import 'package:go_router/go_router.dart';
import '../screens/admin_screen.dart';
import '../screens/auth_screens.dart';
import '../screens/goods_ledger_screen.dart';
import '../screens/guest_invite_screen.dart';
import '../screens/my_page_screen.dart';
import '../screens/reservation_create_screen.dart';
import '../screens/reservation_detail_screen.dart';
import '../screens/schedule_screen.dart';
import '../widgets/app_shell.dart';

final appRouter = GoRouter(
  initialLocation: '/',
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
          path: '/goods',
          builder: (context, state) => const GoodsLedgerScreen(),
        ),
        GoRoute(
          path: '/me',
          builder: (context, state) => const MyPageScreen(),
        ),
        GoRoute(
          path: '/reservations/new',
          builder: (context, state) => const ReservationCreateScreen(),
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
      builder: (context, state) => const AdminScreen(),
    ),
  ],
);
