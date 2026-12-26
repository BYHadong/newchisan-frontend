import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:newchisan_frontend/main.dart';
import 'package:newchisan_frontend/models/models.dart';
import 'package:newchisan_frontend/router/app_router.dart';
import 'package:newchisan_frontend/state/app_state.dart';

void main() {
  testWidgets('Home schedule renders 4 nav items, joins, and toggles calendar',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ProviderScope(child: NewchisanApp()));
    await tester.pumpAndSettle();

    expect(find.text('뉴치산 통합 관리 사이트'), findsOneWidget);
    expect(find.text('✦'), findsNothing);
    expect(find.text('다가오는 일정'), findsOneWidget);
    expect(find.text('일정'), findsOneWidget);
    expect(find.text('공지사항'), findsWidgets);
    expect(find.text('굿즈대장'), findsOneWidget);
    expect(find.text('임시 사용'), findsOneWidget);
    expect(find.text('마이페이지'), findsOneWidget);
    expect(find.text('새 예약'), findsNothing);
    expect(find.text('새 예약 만들기'), findsOneWidget);

    await tester.tap(find.text('참가하기'));
    await tester.pumpAndSettle();
    expect(find.text('참가 취소'), findsOneWidget);

    await tester.tap(find.text('캘린더'));
    await tester.pumpAndSettle();
    expect(find.text('14'), findsWidgets);
  });

  testWidgets('Temporary Use flow registers and shows completion screen',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ProviderScope(child: NewchisanApp()));
    await tester.pumpAndSettle();

    appRouter.go('/temp-use');
    await tester.pumpAndSettle();
    expect(find.text('임시 사용 3건'), findsOneWidget);

    await tester.tap(find.text('임시 사용 등록'));
    await tester.pumpAndSettle();
    expect(find.text('사용 날짜'), findsOneWidget);

    await tester.tap(find.text('임시 사용 등록하기'));
    await tester.pumpAndSettle();
    expect(find.text('임시 사용을 등록했어요'), findsOneWidget);
  });

  testWidgets('Goods Ledger verify flow completes receipt', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ProviderScope(child: NewchisanApp()));
    await tester.pumpAndSettle();

    final element = tester.element(find.byType(NewchisanApp));
    final container = ProviderScope.containerOf(element);
    container
        .read(currentUserProvider.notifier)
        .login(email: 'jiho@example.com');

    appRouter.go('/goods');
    await tester.pumpAndSettle();
    expect(find.text('독서 모임 나눔 도서'), findsWidgets);

    await tester.tap(find.text('수령 인증하기'));
    await tester.pumpAndSettle();
    expect(find.text('수령 인증'), findsOneWidget);

    await tester.tap(find.text('수령 완료하기'));
    await tester.pumpAndSettle();
    expect(find.text('수령을 기록했어요'), findsOneWidget);
  });

  testWidgets('Guest Invite deep link submits nickname and completes',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ProviderScope(child: NewchisanApp()));
    await tester.pumpAndSettle();

    appRouter.go('/invite/autumn-book-1114');
    await tester.pumpAndSettle();
    expect(find.text('모임에 초대받았어요'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('guest-nickname-field')), '달빛책방');
    await tester.enterText(find.byKey(const Key('guest-pin-field')), '1234');
    await tester.tap(find.widgetWithText(FilledButton, '게스트로 참가하기'));
    await tester.pumpAndSettle();
    expect(find.text('참가가 완료됐어요!'), findsOneWidget);
    expect(find.text('달빛책방 님, 모임에서 만나요.'), findsOneWidget);
  });

  testWidgets('Auth guard redirects logged-out user to /login but allows /invite/:token',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ProviderScope(child: NewchisanApp()));
    await tester.pumpAndSettle();

    final element = tester.element(find.byType(NewchisanApp));
    final container = ProviderScope.containerOf(element);
    container.read(currentUserProvider.notifier).logout();

    appRouter.go('/');
    await tester.pumpAndSettle();
    expect(find.text('이메일과 비밀번호를 입력해 주세요.'), findsOneWidget);

    appRouter.go('/invite/autumn-book-1114');
    await tester.pumpAndSettle();
    expect(find.text('모임에 초대받았어요'), findsOneWidget);
  });

  testWidgets('MyPageScreen displays currentUserProvider and logs out to /login',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ProviderScope(child: NewchisanApp()));
    await tester.pumpAndSettle();

    appRouter.go('/me');
    await tester.pumpAndSettle();
    expect(find.text('최하늘'), findsWidgets);
    expect(find.text('haneul@example.com'), findsOneWidget);

    await tester.tap(find.widgetWithText(OutlinedButton, '로그아웃'));
    await tester.pumpAndSettle();
    expect(find.text('이메일과 비밀번호를 입력해 주세요.'), findsOneWidget);
  });

  testWidgets('Role-based UI toggles between GENERAL, MEMBERSHIP, and ADMIN',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ProviderScope(child: NewchisanApp()));
    await tester.pumpAndSettle();

    final element = tester.element(find.byType(NewchisanApp));
    final container = ProviderScope.containerOf(element);

    appRouter.go('/');
    await tester.pumpAndSettle();
    expect(find.text('새 예약 만들기'), findsOneWidget);

    container.read(roleProvider.notifier).setRole(UserRole.general);
    await tester.pumpAndSettle();
    expect(find.text('새 예약 만들기'), findsNothing);

    container.read(roleProvider.notifier).setRole(UserRole.admin);
    await tester.pumpAndSettle();
    expect(find.text('새 예약 만들기'), findsOneWidget);
    expect(find.text('운영 콘솔'), findsOneWidget);
  });

  testWidgets('AppShell does not expose role switcher menu to users',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ProviderScope(child: NewchisanApp()));
    await tester.pumpAndSettle();

    appRouter.go('/');
    await tester.pumpAndSettle();

    expect(find.byType(PopupMenuButton<String>), findsNothing);
    expect(find.text('미리보기 등급 전환'), findsNothing);
    expect(find.text('운영자로 보기'), findsNothing);
  });

  testWidgets(
      'MyPageScreen shows pending goods to receive for current user and navigates to verify',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ProviderScope(child: NewchisanApp()));
    await tester.pumpAndSettle();

    final element = tester.element(find.byType(NewchisanApp));
    final container = ProviderScope.containerOf(element);
    container.read(goodsProvider.notifier).addGoods(
          name: '봄맞이 엽서 세트',
          giver: '김서윤',
          receiver: '최하늘',
          description: '사물함에 넣어두었어요.',
        );

    appRouter.go('/me');
    await tester.pumpAndSettle();

    expect(find.text('수령해야 할 굿즈'), findsOneWidget);
    expect(find.text('1건'), findsOneWidget);
    expect(find.text('봄맞이 엽서 세트'), findsOneWidget);

    await tester.tap(find.text('수령 인증'));
    await tester.pumpAndSettle();
    expect(find.text('수령 인증'), findsOneWidget);
    expect(find.text('수령 완료하기'), findsOneWidget);
  });

  testWidgets(
      'GoodsCreateScreen supports Discord-style @mention autocomplete and tags receiver',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ProviderScope(child: NewchisanApp()));
    await tester.pumpAndSettle();

    appRouter.go('/goods/new');
    await tester.pumpAndSettle();

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), '응원 슬로건');
    await tester.enterText(fields.at(2), '@박');
    await tester.pumpAndSettle();

    expect(find.text('@박지호'), findsOneWidget);
    await tester.tap(find.text('@박지호'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('굿즈 등록하기'));
    await tester.pumpAndSettle();

    expect(find.text('응원 슬로건'), findsWidgets);
    expect(find.text('@박지호'), findsWidgets);
  });

  testWidgets(
      'Reservation detail shows edit/delete for admin and deletes after confirm',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ProviderScope(child: NewchisanApp()));
    await tester.pumpAndSettle();

    final element = tester.element(find.byType(NewchisanApp));
    final container = ProviderScope.containerOf(element);
    container.read(roleProvider.notifier).setRole(UserRole.admin);

    appRouter.go('/');
    await tester.pumpAndSettle();

    expect(find.text('수정'), findsOneWidget);
    expect(find.text('삭제'), findsOneWidget);

    await tester.tap(find.text('삭제'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, '삭제하기'));
    await tester.pumpAndSettle();

    expect(find.text('가을 독서 모임'), findsNothing);
  });

  testWidgets('Reservation detail hides edit/delete for non-host member',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ProviderScope(child: NewchisanApp()));
    await tester.pumpAndSettle();

    appRouter.go('/');
    await tester.pumpAndSettle();

    expect(find.text('삭제'), findsNothing);
  });

  testWidgets('Admin console shows distinct membership badges',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ProviderScope(child: NewchisanApp()));
    await tester.pumpAndSettle();

    final element = tester.element(find.byType(NewchisanApp));
    final container = ProviderScope.containerOf(element);
    container.read(roleProvider.notifier).setRole(UserRole.admin);

    appRouter.go('/admin');
    await tester.pumpAndSettle();

    expect(find.text('멤버십 해제'), findsOneWidget);
    expect(find.text('멤버십 부여'), findsOneWidget);
    expect(find.text('운영자'), findsWidgets);
  });

  testWidgets('Photo drop zone shows drag/paste guide and no sample photos',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ProviderScope(child: NewchisanApp()));
    await tester.pumpAndSettle();

    appRouter.go('/goods/new');
    await tester.pumpAndSettle();

    expect(find.textContaining('드래그하거나 붙여넣기'), findsOneWidget);
    expect(find.image(const AssetImage('assets/images/event_book.png')),
        findsNothing);

    appRouter.go('/reservations/new');
    await tester.pumpAndSettle();
    expect(find.textContaining('드래그하거나 붙여넣기'), findsOneWidget);
  });
}
