import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:table_calendar/table_calendar.dart';

import 'package:newchisan_frontend/main.dart';
import 'package:newchisan_frontend/models/models.dart';
import 'package:newchisan_frontend/router/app_router.dart';
import 'package:newchisan_frontend/state/app_state.dart';
import 'package:newchisan_frontend/widgets/app_image.dart';
import 'package:newchisan_frontend/widgets/goods_filter_dialog.dart';
import 'package:newchisan_frontend/widgets/image_lightbox.dart';
import 'package:newchisan_frontend/widgets/temp_use_filter_dialog.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('ko_KR');
  });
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

    final targetTops = ['전체', '굿즈명', '전달자', '수령자']
        .map((l) => tester
            .getTopLeft(find.widgetWithText(ChoiceChip, l).first)
            .dy)
        .toSet();
    expect(targetTops.length, 1);

    final statusTops = ['전체', '수령 대기', '수령 완료']
        .map((l) => tester
            .getTopLeft(find.widgetWithText(ChoiceChip, l).last)
            .dy)
        .toSet();
    expect(statusTops.length, 1);

    // Narrow mobile (360x640) while dialog is open: dynamically reflows and wraps cleanly to <= 2 lines without overflow.
    tester.view.physicalSize = const Size(360, 640);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    final mobileTops = ['전체', '굿즈명', '전달자', '수령자']
        .map((l) => tester
            .getTopLeft(find.widgetWithText(ChoiceChip, l).first)
            .dy)
        .toSet();
    expect(mobileTops.length, lessThanOrEqualTo(2));
  });

  testWidgets('GoodsEditDialog renders cleanly without overflow on 360x640 mobile',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ProviderScope(child: NewchisanApp()));
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(NewchisanApp)),
    );
    container.read(goodsProvider.notifier).addGoods(
          name: '모바일 편집 굿즈',
          giver: '최하늘',
          receiver: '박지호',
          receivers: const [GoodsReceiver(id: 'm-2', nickname: '박지호')],
          description: '360x640 다이얼로그 테스트',
        );

    appRouter.go('/goods');
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('굿즈 관리').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('수정'));
    await tester.pumpAndSettle();

    expect(find.text('굿즈 수정'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Editing received goods receiver shows reset banner and resets status to pending',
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
          name: '리셋 테스트 굿즈',
          giver: '최하늘',
          receiver: '박지호',
          receivers: const [GoodsReceiver(id: 'm-2', nickname: '박지호')],
          description: '수령자 변경 리셋 확인',
        );
    final goodsId = container.read(goodsProvider).first.id;
    container.read(goodsProvider.notifier).verifyReceipt(goodsId);

    appRouter.go('/goods');
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('굿즈 관리').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('수정'));
    await tester.pumpAndSettle();

    expect(
      find.text('수령자를 변경하면 수령 상태가 "수령 대기"로 초기화됩니다.'),
      findsNothing,
    );

    // Replace @박지호 with @윤지민
    final dialogFinder = find.byType(AlertDialog);
    final chipInDialog =
        find.descendant(of: dialogFinder, matching: find.byType(InputChip));
    tester.widget<InputChip>(chipInDialog).onDeleted!();
    await tester.pumpAndSettle();

    final mentionField =
        find.descendant(of: dialogFinder, matching: find.byType(TextField)).at(2);
    await tester.enterText(mentionField, '@윤');
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: dialogFinder,
        matching: find.widgetWithText(ListTile, '@윤지민'),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('수령자를 변경하면 수령 상태가 "수령 대기"로 초기화됩니다.'),
      findsOneWidget,
    );

    await tester.tap(find.widgetWithText(FilledButton, '저장'));
    await tester.pumpAndSettle();

    final updated =
        container.read(goodsProvider).firstWhere((g) => g.id == goodsId);
    expect(updated.isReceived, isFalse);
    expect(updated.receivedDate, '미수령');
    expect(updated.verificationPhotoAsset, isNull);
    expect(updated.receivers.map((r) => r.id), ['m-3']);

    // New receiver 윤지민 can now verify receipt
    container
        .read(currentUserProvider.notifier)
        .login(email: 'jimin@example.com');
    await tester.pumpAndSettle();
    final verifyBtn = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, '수령 인증하기'),
    );
    expect(verifyBtn.onPressed, isNotNull);
  });

  testWidgets(
      'AdminScreen shows schedule category chip and supports search/filter/sort on reservations and participants',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ProviderScope(child: NewchisanApp()));
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(NewchisanApp)),
    );
    container
        .read(currentUserProvider.notifier)
        .login(email: 'jimin@example.com');
    container.read(roleProvider.notifier).setRole(UserRole.admin);
    await tester.pumpAndSettle();

    appRouter.go('/admin');
    await tester.pumpAndSettle();

    // Reservations tab: search by date & role tag chips
    await tester.tap(find.text('예약'));
    await tester.pumpAndSettle();
    expect(find.text('전체 예약 관리'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('admin-reservations-search')),
      '11월 14일',
    );
    await tester.pumpAndSettle();
    expect(find.text('가을 독서 모임'), findsOneWidget);

    // Participants tab: category chip + role filter + search
    await tester.tap(find.text('참가 신청'));
    await tester.pumpAndSettle();
    expect(find.text('참가 신청 현황'), findsOneWidget);
    expect(find.text('참가 일정'), findsWidgets);
    expect(find.byIcon(Icons.event_note_outlined), findsWidgets);

    // Filter by 게스트 role chip
    await tester.tap(find.widgetWithText(ChoiceChip, '게스트'));
    await tester.pumpAndSettle();
    expect(find.textContaining('[게스트 · 초대:'), findsWidgets);
  });

  testWidgets(
      'TempUseListScreen supports calendar filter without auto-jump and author edit/delete',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          serverTimeFetcherProvider.overrideWithValue(
            () async => DateTime(2026, 12, 27, 8, 10),
          ),
        ],
        child: const NewchisanApp(),
      ),
    );
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(NewchisanApp)),
    );
    final createdId = container.read(tempUsesProvider.notifier).addTempUse(
          date: DateTime(2026, 11, 25),
          detailPurpose: '캘린더 편집 테스트용 임시 사용',
          requester: '최하늘',
          startTime: '13:00',
          endTime: '15:00',
        );

    appRouter.go('/temp-use');
    await tester.pumpAndSettle();

    // Measure header control right edges in list mode
    final listFilterRight = tester.getTopRight(find.byTooltip('임시 사용 필터')).dx;
    final listToggleRight = tester.getTopRight(find.text('캘린더')).dx;
    expect(listToggleRight - listFilterRight, greaterThan(100));

    // Switch to calendar mode: header controls must stay at the exact same x coordinates
    await tester.tap(find.text('캘린더'));
    await tester.pumpAndSettle();
    expect(tester.getTopRight(find.byTooltip('임시 사용 필터')).dx,
        closeTo(listFilterRight, 0.5));
    expect(tester.getTopRight(find.text('캘린더')).dx,
        closeTo(listToggleRight, 0.5));
    // Initial date is 2026-11-20 (past relative to 2026-12-27) -> '이 날짜로 등록' hidden
    expect(find.text('이 날짜로 등록'), findsNothing);

    // Tap day 25 on calendar: filters list without navigating to /temp-use/new
    await tester.tap(find.text('25').last);
    await tester.pumpAndSettle();
    expect(find.text('임시 사용 등록'), findsOneWidget);
    expect(find.text('캘린더 편집 테스트용 임시 사용'), findsOneWidget);
    expect(find.text('굿즈 정리와 포장'), findsNothing);

    // Edit author's own temp-use item
    await tester.tap(find.byTooltip('임시 사용 수정'));
    await tester.pumpAndSettle();
    expect(find.text('임시 사용 수정'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '수정된 임시 사용 목적');
    await tester.tap(find.text('임시 사용 수정하기'));
    await tester.pumpAndSettle();

    final edited =
        container.read(tempUsesProvider).firstWhere((e) => e.id == createdId);
    expect(edited.detailPurpose, '수정된 임시 사용 목적');

    // Delete author's own temp-use item
    await tester.tap(find.byTooltip('임시 사용 삭제').first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, '삭제'));
    await tester.pumpAndSettle();

    expect(
      container.read(tempUsesProvider).where((e) => e.id == createdId),
      isEmpty,
    );
  });

  testWidgets(
      'TempUse displays HH:mm ~ HH:mm (duration) including 00:00 ~ 23:30 all-day fallback and hides createdAt',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ProviderScope(child: NewchisanApp()));
    await tester.pumpAndSettle();

    appRouter.go('/temp-use');
    await tester.pumpAndSettle();

    expect(find.text('11월 20일 (금) · 14:00 ~ 16:00 (2시간)'), findsOneWidget);
    expect(
        find.text('11월 22일 (일) · 00:00 ~ 23:30 (23시간 30분)'), findsOneWidget);
    expect(find.textContaining('하루'), findsNothing);
    expect(find.text('신청자 김서윤'), findsOneWidget);
    expect(find.text('신청자 박지호'), findsOneWidget);
    expect(find.textContaining('2026.11.14'), findsNothing);
    expect(find.textContaining('2026.11.15'), findsNothing);
    expect(find.textContaining('· 등록'), findsNothing);

    await tester.tap(find.text('굿즈 정리와 포장'));
    await tester.pumpAndSettle();

    expect(find.text('14:00 ~ 16:00 (2시간)'), findsOneWidget);
    expect(find.text('등록 일자'), findsNothing);
    expect(find.textContaining('2026.11.14'), findsNothing);
  });

  testWidgets(
      'TempUseFilterDialog filters by status, owner, sort, empty reset CTA, and syncs with calendar',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ProviderScope(child: NewchisanApp()));
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(NewchisanApp)),
    );
    final now = DateTime.now();
    final futureDate = DateTime(now.year, now.month, now.day)
        .add(const Duration(days: 5));
    container.read(tempUsesProvider.notifier).addTempUse(
          date: futureDate,
          detailPurpose: '미래 예정 임시 사용',
          requester: '최하늘',
          startTime: '10:00',
          endTime: '12:00',
        );

    appRouter.go('/temp-use');
    await tester.pumpAndSettle();

    // Past Nov 2026 items auto-transition to 사용 완료; future item is 예정 1건
    expect(find.text('예정 1건'), findsOneWidget);
    expect(find.text('사용 완료'), findsWidgets);
    expect(find.text('예정'), findsOneWidget);

    // Filter by 예정 + 내 등록만
    await tester.tap(find.byTooltip('임시 사용 필터'));
    await tester.pumpAndSettle();
    expect(find.byType(TempUseFilterDialog), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, '예정'));
    await tester.tap(find.widgetWithText(ChoiceChip, '내 등록만'));
    await tester.tap(find.widgetWithText(ChoiceChip, '최신순'));
    await tester.tap(find.widgetWithText(FilledButton, '적용'));
    await tester.pumpAndSettle();

    expect(find.text('임시 사용 1건'), findsOneWidget);
    expect(find.text('미래 예정 임시 사용'), findsOneWidget);
    expect(find.text('굿즈 정리와 포장'), findsNothing);

    // Calendar mode also applies the active filter
    await tester.tap(find.text('캘린더'));
    await tester.pumpAndSettle();
    final cal = tester.widget<TableCalendar<TempUseItem>>(
      find.byType(TableCalendar<TempUseItem>),
    );
    expect(cal.eventLoader!(DateTime(2026, 11, 20)), isEmpty);
    expect(cal.eventLoader!(futureDate).length, 1);

    // Switch back to list and filter to empty state (사용 중 when none active at 23:59, or 내 등록만 + 사용 완료)
    await tester.tap(find.text('목록순'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('임시 사용 필터'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, '사용 완료'));
    await tester.tap(find.widgetWithText(FilledButton, '적용'));
    await tester.pumpAndSettle();

    expect(find.text('조건에 맞는 임시 사용 내역이 없습니다.'), findsOneWidget);
    expect(find.text('필터 초기화'), findsOneWidget);

    await tester.tap(find.text('필터 초기화'));
    await tester.pumpAndSettle();
    expect(find.text('임시 사용 4건'), findsOneWidget);
  });

  testWidgets(
      'TempUse calendar on 360x640 mobile uses horizontalSwipe, compact rowHeight, and scrolls vertically without overflow',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ProviderScope(child: NewchisanApp()));
    await tester.pumpAndSettle();

    appRouter.go('/temp-use');
    await tester.pumpAndSettle();

    await tester.tap(find.text('캘린더'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    final calendar = tester.widget<TableCalendar<TempUseItem>>(
      find.byType(TableCalendar<TempUseItem>),
    );
    expect(calendar.availableGestures, AvailableGestures.horizontalSwipe);
    expect(calendar.rowHeight, lessThan(50.0));

    final scrollableFinder = find.byType(Scrollable).first;
    final beforeOffset =
        tester.state<ScrollableState>(scrollableFinder).position.pixels;

    await tester.drag(
      find.byType(TableCalendar<TempUseItem>),
      const Offset(0, -260),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    final afterOffset =
        tester.state<ScrollableState>(scrollableFinder).position.pixels;
    expect(afterOffset, greaterThan(beforeOffset));
  });

  testWidgets('TempUseListScreen header renders cleanly on 320x568 without overflow',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ProviderScope(child: NewchisanApp()));
    await tester.pumpAndSettle();

    appRouter.go('/temp-use');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('캘린더'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}


