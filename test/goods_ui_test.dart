import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:newchisan_frontend/main.dart';
import 'package:newchisan_frontend/models/models.dart';
import 'package:newchisan_frontend/router/app_router.dart';
import 'package:newchisan_frontend/state/app_state.dart';
import 'package:newchisan_frontend/widgets/app_image.dart';
import 'package:newchisan_frontend/widgets/goods_filter_dialog.dart';
import 'package:newchisan_frontend/widgets/image_lightbox.dart';

void main() {
  testWidgets(
      'Goods detail uses 4:3 BoxFit.contain photos and opens ImageLightbox with navigation and ESC',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ProviderScope(child: NewchisanApp()));
    await tester.pumpAndSettle();

    appRouter.go('/goods');
    await tester.pumpAndSettle();

    final aspectRatios = tester.widgetList<AspectRatio>(find.byType(AspectRatio));
    expect(aspectRatios.any((a) => (a.aspectRatio - (4 / 3)).abs() < 0.01),
        isTrue);

    final containImages = tester.widgetList<AppImage>(find.byType(AppImage));
    expect(containImages.any((img) => img.fit == BoxFit.contain), isTrue);

    await tester.tap(find.bySemanticsLabel('굿즈 사진 1 크게 보기'));
    await tester.pumpAndSettle();

    expect(find.byType(ImageLightbox), findsOneWidget);
    expect(find.byType(InteractiveViewer), findsOneWidget);
    expect(find.text('1 / 2'), findsOneWidget);

    await tester.tap(find.byTooltip('다음 이미지'));
    await tester.pumpAndSettle();
    expect(find.text('2 / 2'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(find.text('1 / 2'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(find.text('2 / 2'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(ImageLightbox), findsNothing);
  });

  testWidgets(
      'GoodsCreateScreen shows @nickname popup and requires selecting a valid member',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ProviderScope(child: NewchisanApp()));
    await tester.pumpAndSettle();

    appRouter.go('/goods/new');
    await tester.pumpAndSettle();

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), '아크릴 키링');
    await tester.enterText(fields.at(2), '없는회원');
    await tester.pumpAndSettle();

    await tester.tap(find.text('굿즈 등록하기'));
    await tester.pumpAndSettle();
    expect(find.text('@목록에서 수령할 회원을 선택해 주세요.'), findsOneWidget);

    await tester.enterText(fields.at(2), '@박');
    await tester.pumpAndSettle();
    expect(find.text('@박지호'), findsOneWidget);

    await tester.tap(find.text('@박지호'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('굿즈 등록하기'));
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(NewchisanApp)),
    );
    final created = container.read(goodsProvider).firstWhere(
          (g) => g.name == '아크릴 키링',
        );
    expect(created.receiverUserId, 'm-2');
    expect(created.receiver, '박지호');
  });

  testWidgets(
      'Goods receipt verify button is gated to tagged receiver or ADMIN',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ProviderScope(child: NewchisanApp()));
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(NewchisanApp)),
    );
    container.read(goodsProvider.notifier).addGoods(
          name: '한정 포토카드',
          giver: '최하늘',
          receiver: '박지호',
          receiverUserId: 'm-2',
          description: '포토카드 전달',
        );

    appRouter.go('/goods');
    await tester.pumpAndSettle();

    // Current user is 최하늘 (m-1, MEMBERSHIP), not 박지호 (m-2) and not ADMIN
    expect(find.text('지정된 수령자만 수령 확인을 할 수 있어요.'), findsOneWidget);
    final btnDisabled = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, '수령 인증하기'),
    );
    expect(btnDisabled.onPressed, isNull);

    // Switch to tagged receiver 박지호 (m-2)
    container
        .read(currentUserProvider.notifier)
        .login(email: 'jiho@example.com');
    await tester.pumpAndSettle();
    expect(find.text('지정된 수령자만 수령 확인을 할 수 있어요.'), findsNothing);
    final btnReceiver = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, '수령 인증하기'),
    );
    expect(btnReceiver.onPressed, isNotNull);

    // Switch to ADMIN 윤지민 (m-3)
    container
        .read(currentUserProvider.notifier)
        .login(email: 'jimin@example.com');
    await tester.pumpAndSettle();
    final btnAdmin = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, '수령 인증하기'),
    );
    expect(btnAdmin.onPressed, isNotNull);
  });

  testWidgets(
      'GoodsLedgerScreen has single search field, no inline ChoiceChips, and GoodsFilterDialog filters list',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ProviderScope(child: NewchisanApp()));
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(NewchisanApp)),
    );
    container.read(goodsProvider.notifier).addGoods(
          name: '수령완료 아이템',
          giver: '최하늘',
          receiver: '박지호',
          receiverUserId: 'm-2',
          description: '테스트',
        );
    final addedId = container.read(goodsProvider).first.id;
    container.read(goodsProvider.notifier).verifyReceipt(addedId);

    appRouter.go('/goods');
    await tester.pumpAndSettle();

    expect(find.byType(TextField), findsOneWidget);
    expect(find.byType(ChoiceChip), findsNothing);

    await tester.tap(find.byTooltip('검색 필터'));
    await tester.pumpAndSettle();

    expect(find.byType(GoodsFilterDialog), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, '수령 완료'));
    await tester.tap(find.widgetWithText(FilledButton, '적용'));
    await tester.pumpAndSettle();

    expect(find.text('수령완료 아이템'), findsWidgets);
    expect(find.text('독서 모임 나눔 도서'), findsNothing);
  });


  testWidgets('GoodsCreateScreen supports multiple receivers and blocks self-tag',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ProviderScope(child: NewchisanApp()));
    await tester.pumpAndSettle();

    appRouter.go('/goods/new');
    await tester.pumpAndSettle();

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), '단체 굿즈');
    await tester.enterText(fields.at(2), '@');
    await tester.pumpAndSettle();

    // Current user (최하늘) must be hidden from the picker.
    expect(find.text('@최하늘'), findsNothing);
    expect(find.text('@박지호'), findsOneWidget);
    expect(find.text('@윤지민'), findsOneWidget);

    await tester.tap(find.text('@박지호'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(2), '@윤');
    await tester.pumpAndSettle();
    await tester.tap(find.text('@윤지민'));
    await tester.pumpAndSettle();
    expect(find.byType(InputChip), findsNWidgets(2));

    // Self-tag typed manually is rejected.
    await tester.enterText(find.byType(TextField).at(2), '최하늘');
    await tester.tap(find.text('굿즈 등록하기'));
    await tester.pumpAndSettle();
    expect(find.text('자기 자신은 수령자로 지정할 수 없습니다.'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(2), '');
    await tester.tap(find.text('굿즈 등록하기'));
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(NewchisanApp)),
    );
    final created =
        container.read(goodsProvider).firstWhere((g) => g.name == '단체 굿즈');
    expect(created.receivers.map((r) => r.id), ['m-2', 'm-3']);
    expect(created.receiverHandle, '@박지호, @윤지민');
  });

  testWidgets('Goods author can delete own goods; non-author sees no menu',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ProviderScope(child: NewchisanApp()));
    await tester.pumpAndSettle();

    appRouter.go('/goods');
    await tester.pumpAndSettle();
    // Mock goods g-1 was registered by someone else.
    expect(find.byTooltip('굿즈 관리'), findsNothing);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(NewchisanApp)),
    );
    container.read(goodsProvider.notifier).addGoods(
          name: '내가 올린 굿즈',
          giver: '최하늘',
          receiver: '박지호',
          receivers: const [GoodsReceiver(id: 'm-2', nickname: '박지호')],
          description: '삭제 테스트',
        );
    await tester.pumpAndSettle();
    expect(find.byTooltip('굿즈 관리'), findsWidgets);

    await tester.tap(find.byTooltip('굿즈 관리').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('삭제'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, '삭제'));
    await tester.pumpAndSettle();

    expect(
      container.read(goodsProvider).where((g) => g.name == '내가 올린 굿즈'),
      isEmpty,
    );
  });

  testWidgets('Goods ledger @ search opens mention picker and filters by user',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ProviderScope(child: NewchisanApp()));
    await tester.pumpAndSettle();

    appRouter.go('/goods');
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), '@윤');
    await tester.pumpAndSettle();
    await tester.tap(find.text('@윤지민'));
    await tester.pumpAndSettle();
    expect(find.text('등록된 굿즈 기록이 없습니다.'), findsOneWidget);

    tester.widget<InputChip>(find.byType(InputChip)).onDeleted!();
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '@박');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, '@박지호'));
    await tester.pumpAndSettle();
    expect(find.text('독서 모임 나눔 도서'), findsWidgets);
  });

  testWidgets('Goods filter dialog keeps search target chips on one line',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ProviderScope(child: NewchisanApp()));
    await tester.pumpAndSettle();
    appRouter.go('/goods');
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('검색 필터'));
    await tester.pumpAndSettle();

    final tops = ['전체', '굿즈명', '전달자', '수령자']
        .map((l) => tester
            .getTopLeft(find.widgetWithText(ChoiceChip, l).first)
            .dy)
        .toSet();
    expect(tops.length, 1);
  });
}


