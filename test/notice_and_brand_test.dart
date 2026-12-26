import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:newchisan_frontend/main.dart';
import 'package:newchisan_frontend/models/models.dart';
import 'package:newchisan_frontend/router/app_router.dart';
import 'package:newchisan_frontend/state/app_state.dart';
import 'package:newchisan_frontend/widgets/notice_filter_dialog.dart';

class _EmptyNoticesNotifier extends NoticesNotifier {
  @override
  List<NoticeItem> build() => const [];
}

void main() {
  testWidgets(
      'NoticeScreen supports split view, live search, NoticeFilterDialog, and empty reset CTA',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ProviderScope(child: NewchisanApp()));
    await tester.pumpAndSettle();

    appRouter.go('/notices');
    await tester.pumpAndSettle();

    expect(find.text('공지 3건'), findsOneWidget);
    expect(find.text('[필독] 파티룸 예약 및 취소 안내'), findsWidgets);

    // Search by body content
    await tester.enterText(find.byKey(const Key('notice-search-field')), '분리수거');
    await tester.pumpAndSettle();
    expect(find.text('공지 1건'), findsOneWidget);
    expect(find.text('파티룸 이용 수칙 및 퇴실 정리 안내'), findsWidgets);

    // Clear search
    await tester.tap(find.byTooltip('검색어 지우기'));
    await tester.pumpAndSettle();
    expect(find.text('공지 3건'), findsOneWidget);

    // Open filter dialog -> oldest sort keeps pinned notice at top
    await tester.tap(find.byTooltip('공지사항 필터'));
    await tester.pumpAndSettle();
    expect(find.byType(NoticeFilterDialog), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, '오래된순'));
    await tester.tap(find.widgetWithText(FilledButton, '적용'));
    await tester.pumpAndSettle();

    final pinnedY =
        tester.getTopLeft(find.text('[필독] 파티룸 예약 및 취소 안내').first).dy;
    final facilityY =
        tester.getTopLeft(find.text('빔프로젝터 및 음향 장비 사용 안내').first).dy;
    final rulesY =
        tester.getTopLeft(find.text('파티룸 이용 수칙 및 퇴실 정리 안내').first).dy;
    expect(pinnedY, lessThan(facilityY));
    expect(facilityY, lessThan(rulesY));

    // Combine filter for empty state -> verify reset CTA
    await tester.tap(find.byTooltip('공지사항 필터'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, '중요 공지만'));
    await tester.tap(find.widgetWithText(ChoiceChip, '시설/장비'));
    await tester.tap(find.widgetWithText(FilledButton, '적용'));
    await tester.pumpAndSettle();

    expect(find.text('조건에 맞는 공지사항이 없습니다.'), findsOneWidget);
    await tester.tap(find.text('필터 초기화'));
    await tester.pumpAndSettle();
    expect(find.text('공지 3건'), findsOneWidget);
  });

  testWidgets(
      'ScheduleScreen shows pinned notice banner and navigates to /notices; hides when empty',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ProviderScope(child: NewchisanApp()));
    await tester.pumpAndSettle();
    appRouter.go('/');
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('home-notice-banner')), findsOneWidget);
    expect(find.text('[필독] 파티룸 예약 및 취소 안내'), findsOneWidget);
    expect(find.text('전체 공지'), findsOneWidget);

    await tester.tap(find.text('전체 공지'));
    await tester.pumpAndSettle();
    expect(find.text('공지 3건'), findsOneWidget);

    // Empty notices hides banner (use UniqueKey to mount a fresh ProviderScope)
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          noticesProvider.overrideWith(_EmptyNoticesNotifier.new),
        ],
        child: const NewchisanApp(),
      ),
    );
    await tester.pumpAndSettle();
    appRouter.go('/');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('home-notice-banner')), findsNothing);
  });

  testWidgets(
      'AdminScreen notices tab supports create, pin toggle, edit, and delete',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ProviderScope(child: NewchisanApp()));
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(NewchisanApp)),
    );
    container.read(roleProvider.notifier).setRole(UserRole.admin);

    appRouter.go('/admin?tab=notices');
    await tester.pumpAndSettle();
    expect(find.text('공지사항 관리'), findsOneWidget);
    expect(find.text('공지 3건'), findsOneWidget);

    // Create notice
    await tester.tap(find.byKey(const Key('admin-new-notice-btn')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('notice-editor-title')),
      '신규 테스트 공지',
    );
    await tester.enterText(
      find.byKey(const Key('notice-editor-content')),
      '테스트 본문입니다.',
    );
    await tester.tap(find.widgetWithText(FilledButton, '등록하기'));
    await tester.pumpAndSettle();
    expect(find.text('공지 4건'), findsOneWidget);
    expect(find.text('신규 테스트 공지'), findsOneWidget);

    // Toggle pin on newly created notice
    await tester.tap(find.byTooltip('상단 고정').first);
    await tester.pumpAndSettle();
    final created = container
        .read(noticesProvider)
        .firstWhere((n) => n.title == '신규 테스트 공지');
    expect(created.isPinned, isTrue);

    // Edit notice
    await tester.tap(find.byTooltip('공지 수정').first);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('notice-editor-title')),
      '수정된 테스트 공지',
    );
    await tester.tap(find.widgetWithText(FilledButton, '수정 저장'));
    await tester.pumpAndSettle();
    expect(find.text('수정된 테스트 공지'), findsOneWidget);

    // Delete notice
    await tester.tap(find.byTooltip('공지 삭제').first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, '삭제'));
    await tester.pumpAndSettle();
    expect(find.text('수정된 테스트 공지'), findsNothing);
    expect(find.text('공지 3건'), findsOneWidget);
  });

  for (final size in [const Size(320, 568), const Size(390, 844)]) {
    testWidgets(
        'Branding & 5-tab NavigationBar render cleanly without ✦ or overflow at ${size.width.toInt()}x${size.height.toInt()}',
        (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const ProviderScope(child: NewchisanApp()));
      await tester.pumpAndSettle();

      final container = ProviderScope.containerOf(
        tester.element(find.byType(NewchisanApp)),
      );
      container.read(roleProvider.notifier).setRole(UserRole.admin);

      for (final path in ['/', '/notices', '/goods', '/temp-use', '/me', '/admin']) {
        appRouter.go(path);
        await tester.pumpAndSettle();
        expect(find.text('✦'), findsNothing, reason: '✦ found on $path');
        expect(find.textContaining('✦'), findsNothing,
            reason: '✦ text found on $path');
        expect(find.text('뉴치산 통합 관리 사이트'), findsOneWidget,
            reason: 'Brand title missing on $path');
        expect(tester.takeException(), isNull,
            reason: 'Layout exception on $path at $size');
      }

      appRouter.go('/');
      await tester.pumpAndSettle();
      final navBar = tester.widget<NavigationBar>(find.byType(NavigationBar));
      expect(navBar.destinations.length, 5);
    });
  }
}
