import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:newchisan_frontend/models/models.dart';
import 'package:newchisan_frontend/screens/auth_screens.dart';
import 'package:newchisan_frontend/screens/reservation_create_screen.dart';
import 'package:newchisan_frontend/state/app_state.dart';
import 'package:newchisan_frontend/theme/app_theme.dart';
import 'package:newchisan_frontend/widgets/themed_pickers.dart';

void main() {
  test('buildAppTheme configures NanumGothic fontFamily and fallback', () {
    final theme = buildAppTheme();
    expect(theme.textTheme.bodyMedium?.fontFamily, 'NanumGothic');
    expect(
      theme.textTheme.bodyMedium?.fontFamilyFallback,
      contains('NanumGothic'),
    );
  });

  test('AppCalendarConfig formats numeric yyyy.MM and Korean weekdays', () {
    expect(AppCalendarConfig.locale, 'ko_KR');
    expect(AppCalendarConfig.formatYearMonth(DateTime(2026, 12, 24)), '2026.12');
    expect(AppCalendarConfig.formatFullDate(DateTime(2026, 12, 5)), '2026.12.05');
    // 2026-12-24 is Thursday (목)
    expect(AppCalendarConfig.weekdayText(DateTime(2026, 12, 24)), '목');
    // 2026-12-27 is Sunday (일)
    expect(AppCalendarConfig.weekdayText(DateTime(2026, 12, 27)), '일');
  });

  testWidgets('ThemedDateField opens popup calendar and commits on 완료',
      (tester) async {
    DateTime? committed;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: ThemedDateField(
              label: '날짜',
              value: DateTime(2026, 12, 24),
              firstDate: DateTime(2026, 1, 1),
              lastDate: DateTime(2027, 12, 31),
              onChanged: (d) => committed = d,
            ),
          ),
        ),
      ),
    );

    expect(find.text('날짜'), findsOneWidget);
    expect(find.text('2026.12.24'), findsOneWidget);

    await tester.tap(find.text('2026.12.24'));
    await tester.pumpAndSettle();

    expect(find.text('2026.12'), findsOneWidget);
    expect(find.text('취소'), findsOneWidget);
    expect(find.text('완료'), findsOneWidget);

    // Navigate to next month (2027.01)
    await tester.tap(find.byTooltip('다음 달'));
    await tester.pumpAndSettle();
    expect(find.text('2027.01'), findsOneWidget);

    // Select day 15 and confirm
    await tester.tap(find.text('15'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('완료'));
    await tester.pumpAndSettle();

    expect(committed, DateTime(2027, 1, 15));
  });

  testWidgets('ThemedTimeField opens 30-min slot list and selects slot',
      (tester) async {
    TimeOfDay? selected;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: ThemedTimeField(
              label: '시작 시간',
              value: const TimeOfDay(hour: 14, minute: 0),
              onChanged: (t) => selected = t,
            ),
          ),
        ),
      ),
    );

    expect(find.text('시작 시간'), findsOneWidget);
    expect(find.text('14:00'), findsOneWidget);

    await tester.tap(find.text('14:00'));
    await tester.pumpAndSettle();

    expect(find.text('15:30'), findsOneWidget);
    await tester.tap(find.text('15:30'));
    await tester.pumpAndSettle();

    expect(selected, const TimeOfDay(hour: 15, minute: 30));
  });

  testWidgets('LoginScreen and SignupScreen configure AutofillGroup and hints',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: buildAppTheme(),
          home: const LoginScreen(),
        ),
      ),
    );

    expect(find.byType(AutofillGroup), findsOneWidget);
    final loginFields =
        tester.widgetList<TextField>(find.byType(TextField)).toList();
    expect(loginFields.length, 2);
    expect(loginFields[0].keyboardType, TextInputType.emailAddress);
    expect(
      loginFields[0].autofillHints,
      containsAll([AutofillHints.email, AutofillHints.username]),
    );
    expect(loginFields[1].autofillHints, contains(AutofillHints.password));

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: buildAppTheme(),
          home: const SignupScreen(),
        ),
      ),
    );

    expect(find.byType(AutofillGroup), findsOneWidget);
    final signupFields =
        tester.widgetList<TextField>(find.byType(TextField)).toList();
    expect(signupFields.length, 4);
    expect(signupFields[1].keyboardType, TextInputType.emailAddress);
    expect(
      signupFields[2].autofillHints,
      contains(AutofillHints.newPassword),
    );
  });

  testWidgets(
      'ReservationCreateScreen never submits blank hostName when user name is empty',
      (tester) async {
    final container = ProviderContainer(
      overrides: [
        initialSessionProvider.overrideWithValue((
          user: const AppUser(
            id: 'u-empty',
            name: '   ',
            email: 'empty@example.com',
            role: UserRole.membership,
          ),
          access: 'tok',
          refresh: null,
        )),
      ],
    );
    addTearDown(container.dispose);

    final router = GoRouter(
      initialLocation: '/reservations/new',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: Text('home')),
        ),
        GoRoute(
          path: '/reservations/new',
          builder: (_, _) => const Scaffold(body: ReservationCreateScreen()),
        ),
      ],
    );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          theme: buildAppTheme(),
          routerConfig: router,
        ),
      ),
    );

    await tester.enterText(
      find.byType(TextFormField).first,
      '호스트 테스트 모임',
    );
    await tester.ensureVisible(find.text('예약 만들기'));
    await tester.tap(find.text('예약 만들기'));
    await tester.pumpAndSettle();

    final created = container
        .read(reservationsProvider)
        .where((r) => r.title == '호스트 테스트 모임')
        .toList();
    expect(created, isNotEmpty);
    expect(created.first.hostName.trim(), isNotEmpty);
  });
}
