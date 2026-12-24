import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:newchisan_frontend/core/api_client.dart';
import 'package:newchisan_frontend/main.dart';
import 'package:newchisan_frontend/models/models.dart';
import 'package:newchisan_frontend/repositories/app_repositories.dart';
import 'package:newchisan_frontend/router/app_router.dart';
import 'package:newchisan_frontend/screens/reservation_detail_screen.dart';
import 'package:newchisan_frontend/state/app_state.dart';

class _FakeReservationRepository extends ReservationRepository {
  _FakeReservationRepository({this.detailToReturn, this.shouldThrow = false})
      : super(ApiClient());

  final Reservation? detailToReturn;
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
    await tester.pump();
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
    // Compact ScheduleScreen button has '새 예약', but NavigationBar should have 4 destinations
    final navBar = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(navBar.destinations.length, 4);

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
}
