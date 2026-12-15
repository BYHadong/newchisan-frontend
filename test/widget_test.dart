import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:newchisan_frontend/main.dart';
import 'package:newchisan_frontend/router/app_router.dart';

void main() {
  testWidgets('Home schedule renders 5 nav items, joins, and toggles calendar',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ProviderScope(child: NewchisanApp()));
    await tester.pumpAndSettle();

    expect(find.text('뉴치산'), findsOneWidget);
    expect(find.text('다가오는 일정'), findsOneWidget);
    expect(find.text('일정'), findsOneWidget);
    expect(find.text('굿즈대장'), findsOneWidget);
    expect(find.text('임시 사용'), findsOneWidget);
    expect(find.text('마이페이지'), findsOneWidget);
    expect(find.text('새 예약'), findsOneWidget);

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

    await tester.enterText(find.byType(TextField), '달빛책방');
    await tester.tap(find.widgetWithText(FilledButton, '게스트로 참가하기'));
    await tester.pumpAndSettle();
    expect(find.text('참가가 완료됐어요!'), findsOneWidget);
    expect(find.text('달빛책방 님, 모임에서 만나요.'), findsOneWidget);
  });
}
