import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:newchisan_frontend/core/api_client.dart';
import 'package:newchisan_frontend/main.dart';
import 'package:newchisan_frontend/models/models.dart';
import 'package:newchisan_frontend/repositories/app_repositories.dart';
import 'package:newchisan_frontend/router/app_router.dart';
import 'package:newchisan_frontend/screens/guest_invite_screen.dart';
import 'package:newchisan_frontend/screens/reservation_detail_screen.dart';
import 'package:newchisan_frontend/state/app_state.dart';
import 'package:newchisan_frontend/theme/app_theme.dart';
import 'package:newchisan_frontend/widgets/app_image.dart';
import 'package:newchisan_frontend/widgets/image_lightbox.dart';
import 'package:newchisan_frontend/widgets/reservation_detail_panel.dart';

class _FakeReservationRepository extends ReservationRepository {
  _FakeReservationRepository({
    this.detailToReturn,
    this.inviteToReturn,
    this.shouldThrow = false,
  }) : super(ApiClient());

  final Reservation? detailToReturn;
  final InviteDetails? inviteToReturn;
  final bool shouldThrow;
  int fetchDetailCalls = 0;

  @override
  Future<Reservation?> fetchDetail(String id) async {
    fetchDetailCalls++;
    if (shouldThrow) {
      throw const ApiException(message: '네트워크 오류', statusCode: 500);
    }
    return detailToReturn;
  }

  @override
  Future<InviteDetails?> fetchInviteByToken(String token) async {
    return inviteToReturn;
  }
}

class _EmptyReservationsNotifier extends ReservationsNotifier {
  @override
  List<Reservation> build() => const [];
}

void main() {
  testWidgets(
      'ReservationDetailScreen fetches detail & notice when state is empty',
      (tester) async {
    final fakeRepo = _FakeReservationRepository(
      detailToReturn: Reservation(
        id: '99',
        dateLabel: '12월 1일 (화) · 19:00',
        fullDateTimeLabel: '2026년 12월 1일 (화) · 19:00–21:00',
        startDate: DateTime(2026, 12, 1, 19, 0),
        title: '연말 북토크',
        description: '한 해를 마무리하는 모임',
        notice: '실내 슬리퍼를 준비해 주세요.',
        hostName: '최하늘',
        hostId: 'm-1',
        imageAsset: 'assets/images/event_book.png',
        inviteToken: 'year-end-99',
        participants: const [],
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          reservationRepositoryProvider.overrideWithValue(fakeRepo),
          reservationsProvider.overrideWith(_EmptyReservationsNotifier.new),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: ReservationDetailScreen(reservationId: '99'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(fakeRepo.fetchDetailCalls, 1);
    expect(find.text('연말 북토크'), findsOneWidget);
    expect(find.text('실내 슬리퍼를 준비해 주세요.'), findsOneWidget);
  });

  testWidgets(
      'ReservationDetailScreen shows error and retry button when detail fetch fails',
      (tester) async {
    final fakeRepo = _FakeReservationRepository(shouldThrow: true);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          reservationRepositoryProvider.overrideWithValue(fakeRepo),
          reservationsProvider.overrideWith(_EmptyReservationsNotifier.new),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: ReservationDetailScreen(reservationId: '404'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('네트워크 오류'), findsOneWidget);
    expect(find.text('다시 시도'), findsOneWidget);
  });

  testWidgets('Guest invite copy SnackBar auto-dismisses after 5 seconds',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ProviderScope(child: NewchisanApp()));
    await tester.pumpAndSettle();

    appRouter.go('/');
    await tester.pumpAndSettle();

    await tester.tap(find.text('게스트 초대 링크 복사'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, '링크 복사'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('게스트 초대 링크가 복사되었습니다:'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.textContaining('게스트 초대 링크가 복사되었습니다:'), findsNothing);
  });

  testWidgets(
      'NavigationRail & NavigationBar omit 새 예약 while /reservations/new still works',
      (tester) async {
    tester.view.physicalSize = const Size(600, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ProviderScope(child: NewchisanApp()));
    await tester.pumpAndSettle();

    appRouter.go('/');
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('새 예약 만들기'), findsNothing);
    // Compact ScheduleScreen button has '새 예약', and NavigationBar should have 5 destinations
    final navBar = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(navBar.destinations.length, 5);

    appRouter.go('/reservations/new');
    await tester.pumpAndSettle();
    expect(find.text('새 예약 만들기'), findsWidgets);
  });

  testWidgets(
      'MyPageScreen shows 내가 등록한 굿즈 and sorts by 최신순, 이름순, 상태순',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ProviderScope(child: NewchisanApp()));
    await tester.pumpAndSettle();

    final element = tester.element(find.byType(NewchisanApp));
    final container = ProviderScope.containerOf(element);
    container.read(goodsProvider.notifier).addGoods(
          name: '다이어리 스티커',
          giver: '최하늘',
          receiver: '박지호',
          description: '스티커',
        );
    final stickerId = container.read(goodsProvider).first.id;
    container.read(goodsProvider.notifier).verifyReceipt(stickerId);
    container.read(goodsProvider.notifier).addGoods(
          name: '가을 엽서',
          giver: '최하늘',
          receiver: '박지호',
          description: '엽서',
        );

    appRouter.go('/me');
    await tester.pumpAndSettle();

    expect(find.text('내가 등록한 굿즈'), findsOneWidget);
    expect(find.text('2건'), findsOneWidget);
    expect(find.text('다이어리 스티커'), findsOneWidget);
    expect(find.text('가을 엽서'), findsOneWidget);

    // Switch sort to 이름순
    await tester.tap(find.text('최신순'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('이름순').last);
    await tester.pumpAndSettle();

    final gaY = tester.getTopLeft(find.text('가을 엽서')).dy;
    final daY = tester.getTopLeft(find.text('다이어리 스티커')).dy;
    expect(gaY, lessThan(daY));

    // Switch sort to 상태순 (수령 대기 first: 가을 엽서 is pending, 다이어리 스티커 is received)
    await tester.tap(find.text('이름순'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('상태순').last);
    await tester.pumpAndSettle();

    final gaY2 = tester.getTopLeft(find.text('가을 엽서')).dy;
    final daY2 = tester.getTopLeft(find.text('다이어리 스티커')).dy;
    expect(gaY2, lessThan(daY2));
  });

  testWidgets('TempUse sorts by useDate + startTime (nulls last) and shows time inputs',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ProviderScope(child: NewchisanApp()));
    await tester.pumpAndSettle();

    final element = tester.element(find.byType(NewchisanApp));
    final container = ProviderScope.containerOf(element);

    // Add same-date items with different startTime and null startTime
    container.read(tempUsesProvider.notifier).addTempUse(
          date: DateTime(2026, 11, 20),
          detailPurpose: '오전 정리',
          requester: '최하늘',
          startTime: '09:00',
          endTime: '11:00',
        );
    container.read(tempUsesProvider.notifier).addTempUse(
          date: DateTime(2026, 11, 20),
          detailPurpose: '시간 미정',
          requester: '최하늘',
        );

    appRouter.go('/temp-use');
    await tester.pumpAndSettle();

    final morningY = tester.getTopLeft(find.text('오전 정리')).dy;
    final afternoonY = tester.getTopLeft(find.text('굿즈 정리와 포장')).dy;
    final nullTimeY = tester.getTopLeft(find.text('시간 미정')).dy;
    expect(morningY, lessThan(afternoonY));
    expect(afternoonY, lessThan(nullTimeY));

    await tester.tap(find.text('임시 사용 등록'));
    await tester.pumpAndSettle();
    expect(find.text('시작 시간 (몇 시부터)'), findsOneWidget);
    expect(find.text('종료 시간 (몇 시까지)'), findsOneWidget);
  });

  test('Invite expiry helpers format remaining time and absolute expiry', () {
    final expiry = DateTime(2026, 12, 24, 10, 30);
    expect(
      formatInviteRemaining(
          expiry, expiry.subtract(const Duration(minutes: 4, seconds: 59))),
      '남은 시간 00:04:59',
    );
    expect(
      formatInviteRemaining(
          expiry, expiry.subtract(const Duration(days: 6, hours: 2))),
      '7일 남음',
    );
    expect(formatInviteRemaining(expiry, expiry), '만료됨');
    expect(formatInviteExpiry(expiry), '2026.12.24 10:30까지');
  });

  testWidgets(
      'Guest invite requires 4-digit PIN, lists participants, and cancels with nickname+PIN',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ProviderScope(child: NewchisanApp()));
    await tester.pumpAndSettle();

    appRouter.go('/invite/autumn-book-1114');
    await tester.pumpAndSettle();
    expect(find.textContaining('참가자 4명'), findsWidgets);

    await tester.enterText(
        find.byKey(const Key('guest-nickname-field')), '달빛책방');
    await tester.enterText(find.byKey(const Key('guest-pin-field')), '12');
    await tester.tap(find.widgetWithText(FilledButton, '게스트로 참가하기'));
    await tester.pumpAndSettle();
    expect(find.text('PIN은 숫자 4자리여야 해요.'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('guest-pin-field')), '1234');
    await tester.tap(find.widgetWithText(FilledButton, '게스트로 참가하기'));
    await tester.pumpAndSettle();
    expect(find.text('참가가 완료됐어요!'), findsOneWidget);
    expect(find.textContaining('달빛책방 · 게스트'), findsOneWidget);

    await tester.tap(find.widgetWithText(OutlinedButton, '등록 취소'));
    await tester.pumpAndSettle();
    final dialogFields = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextField),
    );
    await tester.enterText(dialogFields.at(1), '9999');
    await tester.tap(find.text('등록 취소하기'));
    await tester.pumpAndSettle();
    expect(find.text('닉네임 또는 PIN이 올바르지 않습니다.'), findsOneWidget);

    await tester.enterText(dialogFields.at(1), '1234');
    await tester.tap(find.text('등록 취소하기'));
    await tester.pumpAndSettle();
    expect(find.text('모임에 초대받았어요'), findsOneWidget);
    expect(find.textContaining('달빛책방 · 게스트'), findsNothing);
  });

  testWidgets('Schedule filter dialog filters by status and shows badge',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ProviderScope(child: NewchisanApp()));
    await tester.pumpAndSettle();
    appRouter.go('/');
    await tester.pumpAndSettle();

    expect(find.text('예약 6개'), findsOneWidget);
    await tester.tap(find.byTooltip('일정 필터'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, '마감'));
    await tester.tap(find.widgetWithText(FilledButton, '적용'));
    await tester.pumpAndSettle();
    expect(find.text('예약 0개'), findsOneWidget);
  });

  testWidgets('Join -> cancel -> join again does not duplicate participants',
      (tester) async {
    await tester.pumpWidget(const ProviderScope(child: NewchisanApp()));
    await tester.pumpAndSettle();
    final container =
        ProviderScope.containerOf(tester.element(find.byType(NewchisanApp)));
    final notifier = container.read(reservationsProvider.notifier);

    int mine() => container
        .read(reservationsProvider)
        .firstWhere((r) => r.id == 'res-1')
        .participants
        .where((p) => p.name == '최하늘')
        .length;

    await tester.runAsync(() async {
      for (final expected in [1, 0, 1]) {
        await notifier.toggleJoinAsync(
          reservationId: 'res-1',
          userName: '최하늘',
          userRole: UserRole.membership,
          userId: 'm-1',
        );
        expect(mine(), expected);
      }
    });
  });

  testWidgets('Reservation cover image opens ImageLightbox', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ProviderScope(child: NewchisanApp()));
    await tester.pumpAndSettle();
    appRouter.go('/');
    await tester.pumpAndSettle();

    final panelImage = find.descendant(
      of: find.byType(ReservationDetailPanel),
      matching: find.byType(AppImage),
    );
    await tester.tap(panelImage.first);
    await tester.pumpAndSettle();
    expect(find.byType(ImageLightbox), findsOneWidget);
  });

  testWidgets(
      'Schedule calendar header opens picker, date click filters list with separate create CTA',
      (tester) async {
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
    appRouter.go('/');
    await tester.pumpAndSettle();

    await tester.tap(find.text('캘린더'));
    await tester.pumpAndSettle();

    // Clicking past empty day (2026-11-15) filters list and hides create CTAs
    await tester.tap(find.text('15').first);
    await tester.pumpAndSettle();
    expect(find.text('선택한 날짜에 등록된 일정이 없습니다.'), findsOneWidget);
    expect(find.text('이 날짜로 새 예약'), findsNothing);
    expect(find.text('이 날짜로 새 예약 만들기'), findsNothing);

    // Header picker button opens ThemedDateField dialog; pick future date (2027-01-15)
    await tester.tap(find.byKey(const Key('calendar-header-picker-button')));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(FilledButton, '완료'), findsOneWidget);
    await tester.tap(find.byTooltip('다음 달'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('다음 달'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('15').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, '완료'));
    await tester.pumpAndSettle();

    expect(find.text('선택한 날짜에 등록된 일정이 없습니다.'), findsOneWidget);
    expect(find.text('이 날짜로 새 예약'), findsOneWidget);
    expect(find.text('이 날짜로 새 예약 만들기'), findsOneWidget);
  });

  testWidgets('ScheduleFilterDialog keeps chips on 1 line on desktop',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ProviderScope(child: NewchisanApp()));
    await tester.pumpAndSettle();
    appRouter.go('/');
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('일정 필터'));
    await tester.pumpAndSettle();

    final allY = tester.getTopLeft(find.widgetWithText(ChoiceChip, '전체').first).dy;
    final openY = tester.getTopLeft(find.widgetWithText(ChoiceChip, '모집 중')).dy;
    final closedY = tester.getTopLeft(find.widgetWithText(ChoiceChip, '마감')).dy;
    expect(allY, openY);
    expect(openY, closedY);
  });

  testWidgets(
      'Expired invite before event shows participants and keeps cancel enabled',
      (tester) async {
    tester.view.physicalSize = const Size(360, 760);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final fakeRepo = _FakeReservationRepository(
      inviteToReturn: InviteDetails(
        token: 'expired-before-event',
        inviterName: '최하늘',
        isExpired: true,
        canRegister: false,
        expiresAt: DateTime(2026, 11, 13, 12, 0),
        reservation: Reservation(
          id: 'res-1',
          dateLabel: '11월 14일 (토)',
          fullDateTimeLabel: '2026년 11월 14일 (토)',
          startDate: DateTime(2026, 11, 14, 14, 0),
          endDate: DateTime(2026, 11, 14, 16, 0),
          title: '가을 독서 모임',
          description: '모임',
          notice: '공지',
          hostName: '김서윤',
          imageAsset: 'assets/images/event_book.png',
          inviteToken: 'expired-before-event',
          participants: const [],
        ),
        participants: const [
          Participant(id: 'p-1', name: '김서윤', isHost: true),
          Participant(
            id: 'p-2',
            name: '달콩',
            role: ParticipantRole.guest,
          ),
        ],
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          reservationRepositoryProvider.overrideWithValue(fakeRepo),
        ],
        child: const MaterialApp(
          home: GuestInviteScreen(token: 'expired-before-event'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('invite-expired-banner')), findsOneWidget);
    expect(find.text('가을 독서 모임'), findsOneWidget);
    expect(find.text('달콩 · 게스트'), findsOneWidget);

    final submitBtn = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, '신규 등록 마감'),
    );
    expect(submitBtn.onPressed, isNull);

    final cancelBtn = tester.widget<TextButton>(
      find.widgetWithText(TextButton, '등록 취소'),
    );
    expect(cancelBtn.onPressed, isNotNull);

    // Also verify '등록 취소' ResponsiveAlertDialog renders without overflow on 360x640
    final cancelFinder = find.widgetWithText(TextButton, '등록 취소');
    await tester.ensureVisible(cancelFinder);
    await tester.pumpAndSettle();
    await tester.tap(cancelFinder);
    await tester.pumpAndSettle();
    expect(find.text('등록 취소하기'), findsOneWidget);
    await tester.tap(find.text('닫기'));
    await tester.pumpAndSettle();
  });

  testWidgets(
      'Invite expiry dialog keeps 5 chips on 1 line at 1024/640 and wraps cleanly at 360',
      (tester) async {
    tester.view.physicalSize = const Size(1024, 768);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ProviderScope(child: NewchisanApp()));
    await tester.pumpAndSettle();
    appRouter.go('/');
    await tester.pumpAndSettle();

    await tester.tap(find.text('게스트 초대 링크 복사'));
    await tester.pumpAndSettle();

    const labels = ['5분', '30분', '1시간', '7일', '30일'];
    List<double> ys() => labels
        .map((l) => tester.getTopLeft(find.widgetWithText(ChoiceChip, l)).dy)
        .toList();

    final ys1024 = ys();
    expect(ys1024.toSet().length, 1);

    // Resize while dialog is open to 640x768 -> still 1 single line
    tester.view.physicalSize = const Size(640, 768);
    await tester.pumpAndSettle();
    final ys640 = ys();
    expect(ys640.toSet().length, 1);

    // Resize while dialog is open to 360x640 -> wraps cleanly to 2 lines
    tester.view.physicalSize = const Size(360, 640);
    await tester.pumpAndSettle();
    final ys360 = ys();
    expect(ys360.toSet().length, 2);

    await tester.tap(find.widgetWithText(TextButton, '취소'));
    await tester.pumpAndSettle();
  });

  testWidgets(
      'Schedule shows recruitment badges, host toggles 모집 마감/재개, and non-joined cannot join while joined can cancel',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ProviderScope(child: NewchisanApp()));
    await tester.pumpAndSettle();
    appRouter.go('/');
    await tester.pumpAndSettle();

    expect(find.text('모집 중'), findsWidgets);

    // Select res-4 where 최하늘 is host
    await tester.tap(find.text('커피 테이스팅'));
    await tester.pumpAndSettle();
    expect(find.text('모집 마감'), findsOneWidget);
    final openToggleBtn = tester.widget<OutlinedButton>(
      find.byKey(const Key('recruitment-toggle-button')),
    );
    expect(
      openToggleBtn.style?.backgroundColor?.resolve({}),
      AppColors.recruitmentClosedSoftBg,
    );

    await tester.tap(find.text('모집 마감'));
    await tester.pumpAndSettle();
    expect(find.text('모집 재개'), findsOneWidget);
    expect(find.text('모집 마감'), findsWidgets);
    expect(find.byKey(const Key('detail-recruitment-closed-banner')),
        findsOneWidget);
    final closedToggleBtn = tester.widget<OutlinedButton>(
      find.byKey(const Key('recruitment-toggle-button')),
    );
    expect(
      closedToggleBtn.style?.backgroundColor?.resolve({}),
      AppColors.recruitmentOpenFill,
    );

    // Host must NEVER see 참가 취소 / 참가하기 button on own reservation
    expect(find.widgetWithText(FilledButton, '참가 취소'), findsNothing);
    expect(find.widgetWithText(FilledButton, '참가하기'), findsNothing);

    // Non-host joined participant (최하늘 on res-2 저녁 러닝 크루) still sees 참가 취소 even when closed
    final container =
        ProviderScope.containerOf(tester.element(find.byType(NewchisanApp)));
    await tester.runAsync(() async {
      await container
          .read(reservationsProvider.notifier)
          .setRecruitmentClosedAsync('res-2', true);
    });
    await tester.ensureVisible(find.text('저녁 러닝 크루'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('저녁 러닝 크루'));
    await tester.pumpAndSettle();
    final cancelBtn = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, '참가 취소'),
    );
    expect(cancelBtn.onPressed, isNotNull);

    // Switch to res-1 (where 최하늘 is NOT host and NOT joined) and close it via notifier
    await tester.runAsync(() async {
      await container
          .read(reservationsProvider.notifier)
          .setRecruitmentClosedAsync('res-1', true);
    });
    await tester.ensureVisible(find.text('가을 독서 모임'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('가을 독서 모임'));
    await tester.pumpAndSettle();

    final closedBtn = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, '모집 마감됨'),
    );
    expect(closedBtn.onPressed, isNull);
    expect(
      closedBtn.style?.backgroundColor?.resolve({WidgetState.disabled}),
      AppColors.recruitmentClosedFill,
    );
    expect(
      closedBtn.style?.foregroundColor?.resolve({WidgetState.disabled}),
      Colors.white,
    );

    // Filter by 마감 shows res-1, res-2 and res-4 (3 items)
    await tester.tap(find.byTooltip('일정 필터'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, '마감'));
    await tester.tap(find.widgetWithText(FilledButton, '적용'));
    await tester.pumpAndSettle();
    expect(find.text('예약 3개'), findsOneWidget);
  });

  testWidgets(
      'GuestInviteScreen blocks registration when recruitment is closed while keeping cancel enabled',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final fakeRepo = _FakeReservationRepository(
      inviteToReturn: InviteDetails(
        token: 'closed-invite',
        inviterName: '최하늘',
        isExpired: false,
        canRegister: false,
        expiresAt: DateTime(2026, 12, 30, 12, 0),
        reservation: Reservation(
          id: 'res-1',
          dateLabel: '11월 14일 (토)',
          fullDateTimeLabel: '2026년 11월 14일 (토)',
          startDate: DateTime(2026, 11, 14, 14, 0),
          endDate: DateTime(2026, 11, 14, 16, 0),
          title: '가을 독서 모임',
          description: '모임',
          notice: '공지',
          hostName: '김서윤',
          isRecruitmentClosed: true,
          imageAsset: 'assets/images/event_book.png',
          inviteToken: 'closed-invite',
          participants: const [],
        ),
        participants: const [
          Participant(id: 'p-1', name: '김서윤', isHost: true),
        ],
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          reservationRepositoryProvider.overrideWithValue(fakeRepo),
        ],
        child: const MaterialApp(
          home: GuestInviteScreen(token: 'closed-invite'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('invite-recruitment-closed-banner')),
        findsOneWidget);
    final submitBtn = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, '모집 마감됨'),
    );
    expect(submitBtn.onPressed, isNull);
    expect(
      submitBtn.style?.backgroundColor?.resolve({WidgetState.disabled}),
      AppColors.recruitmentClosedFill,
    );
    expect(
      submitBtn.style?.foregroundColor?.resolve({WidgetState.disabled}),
      Colors.white,
    );
    final cancelBtn = tester.widget<TextButton>(
      find.widgetWithText(TextButton, '등록 취소'),
    );
    expect(cancelBtn.onPressed, isNotNull);
  });

  testWidgets('Mobile 360x640 schedule calendar scrolls without overflow',
      (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ProviderScope(child: NewchisanApp()));
    await tester.pumpAndSettle();
    appRouter.go('/');
    await tester.pumpAndSettle();

    await tester.tap(find.text('캘린더'));
    await tester.pumpAndSettle();

    await tester.drag(find.byType(ListView).first, const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(find.text('가을 독서 모임'), findsOneWidget);
  });

  testWidgets('ImageLightbox.show ignores blank image lists and empty image taps',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () =>
                  ImageLightbox.show(context, images: const ['', '   ']),
              child: const Text('open-empty'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open-empty'));
    await tester.pumpAndSettle();
    expect(find.byType(ImageLightbox), findsNothing);

    final emptyReservation = Reservation(
      id: 'res-empty-img',
      dateLabel: '12월 27일 (일) · 10:00 ~ 12:00 (2시간)',
      fullDateTimeLabel: '2026년 12월 27일 (일) · 10:00 ~ 12:00 (2시간)',
      startDate: DateTime(2026, 12, 27, 10, 0),
      endDate: DateTime(2026, 12, 27, 12, 0),
      title: '이미지 없는 모임',
      description: '설명',
      notice: '공지',
      hostName: '김서윤',
      imageAsset: '',
      inviteToken: 'tok-empty',
      participants: const [],
    );

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 500,
              height: 800,
              child: ReservationDetailPanel(reservation: emptyReservation),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(AppImage).first);
    await tester.pumpAndSettle();
    expect(find.byType(ImageLightbox), findsNothing);
  });

  testWidgets('ScheduleScreen pins ViewModeToggle flush to the right edge',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ProviderScope(child: NewchisanApp()));
    await tester.pumpAndSettle();
    appRouter.go('/');
    await tester.pumpAndSettle();

    final toggleRect = tester.getRect(find.text('캘린더'));
    final filterRect = tester.getRect(find.byTooltip('일정 필터'));
    // Toggle must be far to the right of the filter icon (not floating near middle)
    expect(toggleRect.left - filterRect.right, greaterThan(200));
  });

  testWidgets(
      'MyPageScreen hides 참가 취소 for hosted reservations and shows it for joined non-host reservations',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ProviderScope(child: NewchisanApp()));
    await tester.pumpAndSettle();
    appRouter.go('/me');
    await tester.pumpAndSettle();

    // 최하늘 hosts res-4 (커피 테이스팅), res-6 (주말 사진 산책) -> 2 hosted, NO 참가 취소 on them
    // 최하늘 joins res-2 (저녁 러닝 크루), res-3 (수요 스터디) -> 2 joined, 참가 취소 shown only on those 2
    expect(find.widgetWithText(TextButton, '참가 취소'), findsNWidgets(2));
  });
}
