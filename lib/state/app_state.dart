import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/api_client.dart';
import '../core/server_time.dart';
import '../models/models.dart';
import '../repositories/app_repositories.dart';

final initialSessionProvider =
    Provider<({AppUser? user, String? access, String? refresh})>(
  (_) => (user: null, access: null, refresh: null),
);

final apiClientProvider = Provider<ApiClient>((ref) {
  final client = ApiClient();
  final session = ref.watch(initialSessionProvider);
  if (session.access != null && session.access!.isNotEmpty) {
    client.setTokens(
      accessToken: session.access,
      refreshToken: session.refresh,
    );
  }
  return client;
});

typedef ServerTimeFetcher = Future<DateTime> Function();

final serverTimeFetcherProvider = Provider<ServerTimeFetcher>((ref) {
  final client = ref.watch(apiClientProvider);
  return () => ServerClock.fetchNow(client);
});

final uploadRepositoryProvider = Provider<UploadRepository>(
  (ref) => UploadRepository(ref.watch(apiClientProvider)),
);

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(ref.watch(apiClientProvider)),
);

final reservationRepositoryProvider = Provider<ReservationRepository>(
  (ref) => ReservationRepository(ref.watch(apiClientProvider)),
);

final goodsRepositoryProvider = Provider<GoodsRepository>(
  (ref) => GoodsRepository(ref.watch(apiClientProvider)),
);

final tempUseRepositoryProvider = Provider<TempUseRepository>(
  (ref) => TempUseRepository(ref.watch(apiClientProvider)),
);

final adminRepositoryProvider = Provider<AdminRepository>(
  (ref) => AdminRepository(ref.watch(apiClientProvider)),
);

final noticeRepositoryProvider = Provider<NoticeRepository>(
  (ref) => NoticeRepository(ref.watch(apiClientProvider)),
);

class CurrentUserNotifier extends Notifier<AppUser> {
  @override
  AppUser build() {
    final session = ref.watch(initialSessionProvider);
    if (session.user != null) {
      return session.user!;
    }
    if (ApiConfig.requireAuthOnStart) {
      return const AppUser.guest();
    }
    return const AppUser(
      id: 'm-1',
      name: '최하늘',
      email: 'haneul@example.com',
      role: UserRole.membership,
    );
  }

  Future<void> _persistSession(AppUser user) async {
    if (!ApiConfig.requireAuthOnStart) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final client = ref.read(apiClientProvider);
      if (client.accessToken != null) {
        await prefs.setString('auth_access_token', client.accessToken!);
      }
      if (client.refreshToken != null) {
        await prefs.setString('auth_refresh_token', client.refreshToken!);
      }
      await prefs.setString('auth_user_json', jsonEncode(user.toJson()));
    } catch (_) {}
  }

  Future<void> _clearSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('auth_access_token');
      await prefs.remove('auth_refresh_token');
      await prefs.remove('auth_user_json');
    } catch (_) {}
  }

  void login({required String email}) {
    final members = ref.read(membersProvider);
    final matched = members.where(
      (m) => m.email.toLowerCase() == email.trim().toLowerCase(),
    );
    if (matched.isNotEmpty) {
      final m = matched.first;
      state = AppUser(id: m.id, name: m.name, email: m.email, role: m.role);
      ref.read(roleProvider.notifier).setRole(m.role);
    } else {
      final name = email.split('@').first;
      state = AppUser(
        id: 'u-${DateTime.now().millisecondsSinceEpoch}',
        name: name.isEmpty ? '회원' : name,
        email: email.trim(),
        role: UserRole.general,
      );
      ref.read(roleProvider.notifier).setRole(UserRole.general);
    }
  }

  void signup({required String name, required String email}) {
    ref.read(membersProvider.notifier).addMember(name: name, email: email);
    state = AppUser(
      id: 'u-${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      email: email,
      role: UserRole.general,
    );
    ref.read(roleProvider.notifier).setRole(UserRole.general);
  }

  void logout() {
    ref.read(authRepositoryProvider).logout();
    _clearSession();
    state = const AppUser.guest();
    ref.read(roleProvider.notifier).setRole(UserRole.general);
  }

  Future<void> loginAsync({
    required String email,
    required String password,
  }) async {
    try {
      final user = await ref.read(authRepositoryProvider).login(
            email: email,
            password: password,
          );
      if (user != null) {
        state = user;
        ref.read(roleProvider.notifier).setRole(user.role);
        await _persistSession(user);
        return;
      }
    } on ApiException catch (e) {
      if (ApiConfig.requireAuthOnStart ||
          (e.statusCode != null && e.statusCode! >= 400 && e.statusCode! < 500)) {
        rethrow;
      }
    } catch (_) {
      if (ApiConfig.requireAuthOnStart) rethrow;
    }
    login(email: email);
  }

  Future<void> signupAsync({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final user = await ref.read(authRepositoryProvider).signup(
            name: name,
            email: email,
            password: password,
          );
      if (user != null) {
        state = user;
        ref.read(roleProvider.notifier).setRole(user.role);
        await _persistSession(user);
        return;
      }
    } on ApiException catch (e) {
      if (ApiConfig.requireAuthOnStart ||
          (e.statusCode != null && e.statusCode! >= 400 && e.statusCode! < 500)) {
        rethrow;
      }
    } catch (_) {
      if (ApiConfig.requireAuthOnStart) rethrow;
    }
    signup(name: name, email: email);
  }

  Future<void> refreshMeAsync() async {
    if (!ApiConfig.requireAuthOnStart) return;
    final token = ref.read(apiClientProvider).accessToken;
    if (token == null || token.isEmpty) return;
    try {
      final freshUser = await ref.read(authRepositoryProvider).fetchMe();
      if (freshUser != null) {
        state = freshUser;
        ref.read(roleProvider.notifier).setRole(freshUser.role);
        await _persistSession(freshUser);
      }
    } catch (_) {}
  }
}

final currentUserProvider =
    NotifierProvider<CurrentUserNotifier, AppUser>(CurrentUserNotifier.new);

class RoleNotifier extends Notifier<UserRole> {
  @override
  UserRole build() {
    final session = ref.watch(initialSessionProvider);
    if (session.user != null) {
      return session.user!.role;
    }
    if (ApiConfig.requireAuthOnStart) {
      return UserRole.general;
    }
    return UserRole.membership;
  }

  void setRole(UserRole role) => state = role;
}

final roleProvider = NotifierProvider<RoleNotifier, UserRole>(RoleNotifier.new);

class SelectedReservationIdNotifier extends Notifier<String> {
  @override
  String build() => 'res-1';

  void select(String id) => state = id;
}

final selectedReservationIdProvider =
    NotifierProvider<SelectedReservationIdNotifier, String>(
  SelectedReservationIdNotifier.new,
);

class ReservationsNotifier extends Notifier<List<Reservation>> {
  @override
  List<Reservation> build() {
    if (ApiConfig.requireAuthOnStart) return const [];
    return [
        Reservation(
          id: 'res-1',
          dateLabel: '11월 14일 (토)  ·  14:00',
          fullDateTimeLabel: '2026년 11월 14일 (토)  ·  14:00–16:00',
          startDate: DateTime(2026, 11, 14, 14, 0),
          title: '가을 독서 모임',
          description: '함께 읽은 책에 대해 편하게 이야기해요.',
          notice:
              '이번 모임에서는 각자 최근에 읽은 책 한 권을 소개해요. 인상 깊었던 문장과 함께 이야기를 들려주세요. 모임 시작 10분 전부터 입장할 수 있어요.',
          hostName: '김서윤',
          maxParticipants: 10,
          imageAsset: 'assets/images/event_book.png',
          inviteToken: 'autumn-book-1114',
          participants: const [
            Participant(
              id: 'p-1',
              name: '김서윤',
              role: ParticipantRole.membership,
              isHost: true,
            ),
            Participant(
              id: 'p-2',
              name: '박지호',
              role: ParticipantRole.general,
            ),
            Participant(
              id: 'p-3',
              name: '이은별',
              role: ParticipantRole.membership,
            ),
            Participant(
              id: 'p-4',
              name: '달콩',
              role: ParticipantRole.guest,
              invitedBy: '이은별',
            ),
          ],
        ),
        Reservation(
          id: 'res-2',
          dateLabel: '11월 14일 (토)  ·  19:00',
          fullDateTimeLabel: '2026년 11월 14일 (토)  ·  19:00–20:30',
          startDate: DateTime(2026, 11, 14, 19, 0),
          title: '저녁 러닝 크루',
          description: '가벼운 페이스로 함께 달려요.',
          notice: '파티룸에 짐을 보관한 뒤 한강 코스로 5km 가볍게 달립니다.',
          hostName: '박지호',
          maxParticipants: 12,
          imageAsset: 'assets/images/event_running.png',
          inviteToken: 'evening-run-1114',
          participants: const [
            Participant(
              id: 'p-5',
              name: '박지호',
              role: ParticipantRole.membership,
              isHost: true,
            ),
            Participant(
              id: 'p-6',
              name: '최하늘',
              role: ParticipantRole.membership,
            ),
          ],
        ),
        Reservation(
          id: 'res-3',
          dateLabel: '11월 18일 (수)  ·  20:00',
          fullDateTimeLabel: '2026년 11월 18일 (수)  ·  20:00–21:30',
          startDate: DateTime(2026, 11, 18, 20, 0),
          title: '수요 스터디',
          description: '각자 할 일을 가져와 조용히 집중해요.',
          notice: '노트북, 책 등 각자 집중할 작업물을 챙겨와 주세요.',
          hostName: '이은별',
          maxParticipants: 8,
          imageAsset: 'assets/images/event_study.png',
          inviteToken: 'wed-study-1118',
          participants: const [
            Participant(
              id: 'p-7',
              name: '이은별',
              role: ParticipantRole.membership,
              isHost: true,
            ),
            Participant(
              id: 'p-8',
              name: '최하늘',
              role: ParticipantRole.membership,
            ),
          ],
        ),
        Reservation(
          id: 'res-4',
          dateLabel: '11월 21일 (토)  ·  15:00',
          fullDateTimeLabel: '2026년 11월 21일 (토)  ·  15:00–16:30',
          startDate: DateTime(2026, 11, 21, 15, 0),
          title: '커피 테이스팅',
          description: '원두별 향과 맛을 비교해요.',
          notice: '싱글 오리진 원두 4종을 핸드드립으로 추출해 시음합니다.',
          hostName: '최하늘',
          maxParticipants: 8,
          imageAsset: 'assets/images/event_coffee.png',
          inviteToken: 'coffee-taste-1121',
          participants: const [
            Participant(
              id: 'p-9',
              name: '최하늘',
              role: ParticipantRole.membership,
              isHost: true,
            ),
            Participant(
              id: 'p-10',
              name: '김서윤',
              role: ParticipantRole.membership,
            ),
            Participant(
              id: 'p-11',
              name: '모카',
              role: ParticipantRole.guest,
              invitedBy: '최하늘',
            ),
          ],
        ),
        Reservation(
          id: 'res-5',
          dateLabel: '11월 24일 (화)  ·  19:30',
          fullDateTimeLabel: '2026년 11월 24일 (화)  ·  19:30–21:30',
          startDate: DateTime(2026, 11, 24, 19, 30),
          title: '영화 이야기',
          description: '한 편의 영화에서 기억에 남은 장면을 나눠요.',
          notice: '스포일러 주의! 미리 보고 오시면 더 즐겁게 대화할 수 있어요.',
          hostName: '김서윤',
          maxParticipants: 10,
          imageAsset: 'assets/images/event_movie.png',
          inviteToken: 'movie-talk-1124',
          participants: const [
            Participant(
              id: 'p-12',
              name: '김서윤',
              role: ParticipantRole.membership,
              isHost: true,
            ),
            Participant(
              id: 'p-13',
              name: '박지호',
              role: ParticipantRole.general,
            ),
          ],
        ),
        Reservation(
          id: 'res-6',
          dateLabel: '11월 27일 (금)  ·  17:00',
          fullDateTimeLabel: '2026년 11월 27일 (금)  ·  17:00–18:30',
          startDate: DateTime(2026, 11, 27, 17, 0),
          title: '주말 사진 산책',
          description: '동네 골목을 걸으며 필름 사진을 찍어요.',
          notice: '필름 카메라 또는 스마트폰 모두 환영합니다.',
          hostName: '최하늘',
          maxParticipants: 6,
          imageAsset: 'assets/images/event_photo.png',
          inviteToken: 'photo-walk-1127',
          participants: const [
            Participant(
              id: 'p-14',
              name: '최하늘',
              role: ParticipantRole.membership,
              isHost: true,
            ),
            Participant(
              id: 'p-15',
              name: '이은별',
              role: ParticipantRole.membership,
            ),
          ],
        ),
      ];
  }

  String createReservation({
    required String title,
    required String dateLabel,
    required String fullDateTimeLabel,
    required DateTime startDate,
    required String description,
    required String notice,
    required String imageAsset,
    required int maxParticipants,
    required String hostName,
    required ParticipantRole hostRole,
  }) {
    final id = 'res-${DateTime.now().millisecondsSinceEpoch}';
    final created = Reservation(
      id: id,
      dateLabel: dateLabel,
      fullDateTimeLabel: fullDateTimeLabel,
      startDate: startDate,
      title: title,
      description: description,
      notice: notice,
      hostName: hostName,
      maxParticipants: maxParticipants,
      imageAsset: imageAsset,
      inviteToken: 'invite-$id',
      participants: [
        Participant(
          id: 'p-host-$id',
          name: hostName,
          role: hostRole,
          isHost: true,
        ),
      ],
    );
    state = [created, ...state];
    return id;
  }

  void updateReservation({
    required String id,
    required String title,
    required String dateLabel,
    required String fullDateTimeLabel,
    required DateTime startDate,
    required String description,
    required String notice,
    required String imageAsset,
  }) {
    state = [
      for (final res in state)
        if (res.id == id)
          res.copyWith(
            title: title,
            dateLabel: dateLabel,
            fullDateTimeLabel: fullDateTimeLabel,
            startDate: startDate,
            description: description,
            notice: notice,
            imageAsset: imageAsset,
          )
        else
          res,
    ];
  }

  void toggleJoin(
    String reservationId,
    String memberName,
    ParticipantRole memberRole,
  ) {
    state = [
      for (final res in state)
        if (res.id == reservationId)
          _toggleMember(res, memberName, memberRole)
        else
          res,
    ];
  }

  Reservation _toggleMember(
    Reservation res,
    String memberName,
    ParticipantRole memberRole,
  ) {
    final exists = res.participants.any(
      (p) => !p.isGuest && p.name == memberName,
    );
    if (exists) {
      return res.copyWith(
        participants: res.participants
            .where((p) => p.isGuest || p.name != memberName)
            .toList(),
      );
    }
    return res.copyWith(
      participants: [
        ...res.participants,
        Participant(
          id: 'p-${DateTime.now().millisecondsSinceEpoch}',
          name: memberName,
          role: memberRole,
        ),
      ],
    );
  }

  void addGuest(String token, String guestNickname) {
    state = [
      for (final res in state)
        if (res.inviteToken == token)
          res.copyWith(
            participants: [
              ...res.participants,
              Participant(
                id: 'g-${DateTime.now().millisecondsSinceEpoch}',
                name: guestNickname,
                role: ParticipantRole.guest,
                invitedBy: res.hostName,
              ),
            ],
          )
        else
          res,
    ];
  }

  void deleteReservation(String reservationId) {
    state = state.where((r) => r.id != reservationId).toList();
  }

  Future<void> refreshFromApi({
    int? year,
    int? month,
    bool rethrowError = false,
  }) async {
    try {
      final items = await ref
          .read(reservationRepositoryProvider)
          .fetchReservations(year: year, month: month);
      if (items != null) {
        state = items;
        if (items.isNotEmpty) {
          final currentSelected = ref.read(selectedReservationIdProvider);
          if (!items.any((r) => r.id == currentSelected)) {
            ref
                .read(selectedReservationIdProvider.notifier)
                .select(items.first.id);
          }
        }
      }
    } catch (_) {
      if (rethrowError) rethrow;
    }
  }

  Future<Reservation?> fetchDetailAsync(String id) async {
    final detail = await ref.read(reservationRepositoryProvider).fetchDetail(id);
    if (detail != null) {
      final exists = state.any((r) => r.id == detail.id);
      state = exists
          ? [
              for (final r in state)
                if (r.id == detail.id) detail else r,
            ]
          : [...state, detail];
      ref.read(selectedReservationIdProvider.notifier).select(detail.id);
    }
    return detail;
  }

  Future<String> createReservationAsync({
    required DateTime startDate,
    required DateTime endDate,
    required String title,
    required String description,
    required String notice,
    required String hostName,
    int maxParticipants = 10,
    String imageAsset = '',
  }) async {
    try {
      final created = await ref.read(reservationRepositoryProvider).create(
            title: title,
            description: description,
            notice: notice,
            startAt: startDate,
            endAt: endDate,
            maxParticipants: maxParticipants,
            imageAsset: imageAsset,
          );
      if (created != null) {
        state = [created, ...state];
        return created.id;
      }
    } on ApiException catch (e) {
      if (ApiConfig.requireAuthOnStart &&
          e.statusCode != null &&
          e.statusCode! >= 400 &&
          e.statusCode! < 500) {
        rethrow;
      }
    } catch (_) {}
    return createReservation(
      dateLabel:
          '${startDate.month}월 ${startDate.day}일 · ${startDate.hour.toString().padLeft(2, '0')}:${startDate.minute.toString().padLeft(2, '0')}',
      fullDateTimeLabel:
          '${startDate.year}년 ${startDate.month}월 ${startDate.day}일 · ${startDate.hour.toString().padLeft(2, '0')}:${startDate.minute.toString().padLeft(2, '0')}–${endDate.hour.toString().padLeft(2, '0')}:${endDate.minute.toString().padLeft(2, '0')}',
      startDate: startDate,
      title: title,
      description: description,
      notice: notice,
      hostName: hostName,
      hostRole: ParticipantRole.membership,
      maxParticipants: maxParticipants,
      imageAsset: imageAsset,
    );
  }

  Future<void> updateReservationAsync({
    required String id,
    required DateTime startDate,
    required DateTime endDate,
    required String title,
    required String description,
    required String notice,
    required String imageAsset,
    bool? isRecruitmentClosed,
  }) async {
    try {
      final updated = await ref.read(reservationRepositoryProvider).update(
            id,
            title: title,
            description: description,
            notice: notice,
            startAt: startDate,
            endAt: endDate,
            imageAsset: imageAsset,
            isRecruitmentClosed: isRecruitmentClosed,
          );
      if (updated != null) {
        state = [
          for (final r in state)
            if (r.id == id) updated else r,
        ];
        return;
      }
    } on ApiException catch (e) {
      if (ApiConfig.requireAuthOnStart &&
          e.statusCode != null &&
          e.statusCode! >= 400 &&
          e.statusCode! < 500) {
        rethrow;
      }
    } catch (_) {}
    const weekdays = ['월', '화', '수', '목', '금', '토', '일'];
    final wd = weekdays[startDate.weekday - 1];
    updateReservation(
      id: id,
      title: title,
      dateLabel:
          '${startDate.month}월 ${startDate.day}일 ($wd)  ·  ${startDate.hour.toString().padLeft(2, '0')}:${startDate.minute.toString().padLeft(2, '0')}',
      fullDateTimeLabel:
          '${startDate.year}년 ${startDate.month}월 ${startDate.day}일 ($wd)  ·  ${startDate.hour.toString().padLeft(2, '0')}:${startDate.minute.toString().padLeft(2, '0')}–${endDate.hour.toString().padLeft(2, '0')}:${endDate.minute.toString().padLeft(2, '0')}',
      startDate: startDate,
      description: description,
      notice: notice,
      imageAsset: imageAsset,
    );
    if (isRecruitmentClosed != null) {
      state = [
        for (final r in state)
          if (r.id == id)
            r.copyWith(
              isRecruitmentClosed: isRecruitmentClosed,
              status: isRecruitmentClosed ? '모집 마감' : '모집 중',
            )
          else
            r,
      ];
    }
  }

  Future<void> setRecruitmentClosedAsync(String id, bool closed) async {
    try {
      final updated = await ref.read(reservationRepositoryProvider).update(
            id,
            isRecruitmentClosed: closed,
          );
      if (updated != null) {
        state = [
          for (final r in state)
            if (r.id == id) updated else r,
        ];
        return;
      }
    } on ApiException catch (e) {
      if (ApiConfig.requireAuthOnStart &&
          e.statusCode != null &&
          e.statusCode! >= 400 &&
          e.statusCode! < 500) {
        rethrow;
      }
    } catch (_) {}
    state = [
      for (final r in state)
        if (r.id == id)
          r.copyWith(
            isRecruitmentClosed: closed,
            status: closed ? '모집 마감' : '모집 중',
          )
        else
          r,
    ];
  }

  Future<void> deleteReservationAsync(String reservationId) async {
    try {
      await ref.read(reservationRepositoryProvider).delete(reservationId);
    } on ApiException {
      if (ApiConfig.requireAuthOnStart) rethrow;
    } catch (_) {
      if (ApiConfig.requireAuthOnStart) rethrow;
    }
    deleteReservation(reservationId);
  }

  bool _isMe(Participant p, String? userId, String userName) {
    if (p.isGuest) return false;
    if (userId != null && userId.isNotEmpty && p.userId == userId) return true;
    return userName.trim().isNotEmpty && p.name == userName;
  }

  Future<void> toggleJoinAsync({
    required String reservationId,
    required String userName,
    required UserRole userRole,
    String? userId,
  }) async {
    final target = state.where((r) => r.id == reservationId).firstOrNull;
    final isJoined =
        target?.participants.any((p) => _isMe(p, userId, userName)) ?? false;
    try {
      final repo = ref.read(reservationRepositoryProvider);
      final updated = isJoined
          ? await repo.leave(reservationId)
          : await repo.join(reservationId);
      if (updated != null) {
        state = [
          for (final r in state)
            if (r.id == reservationId) updated else r,
        ];
        return;
      }
    } on ApiException catch (e) {
      if (e.statusCode == 409 || e.statusCode == 404) {
        // Server state differs from local state: resync (single source of truth).
        await refreshFromApi();
        return;
      }
      if (ApiConfig.requireAuthOnStart) {
        await refreshFromApi();
        rethrow;
      }
    } catch (_) {
      if (ApiConfig.requireAuthOnStart) {
        await refreshFromApi();
        rethrow;
      }
    }
    if (userName.trim().isEmpty) return;
    toggleJoin(
      reservationId,
      userName,
      userRole == UserRole.general
          ? ParticipantRole.general
          : ParticipantRole.membership,
    );
  }

  Future<InviteLink> createInviteAsync(
    String reservationId, {
    String expiresIn = '7d',
  }) async {
    try {
      final link = await ref
          .read(reservationRepositoryProvider)
          .createInvite(reservationId, expiresIn: expiresIn);
      if (link != null && link.token.isNotEmpty) {
        return link;
      }
    } catch (_) {
      if (ApiConfig.requireAuthOnStart) rethrow;
    }
    final target = state.where((r) => r.id == reservationId).firstOrNull;
    return InviteLink(
      token: target?.inviteToken ?? 'invite-$reservationId',
    );
  }

  Future<void> removeParticipantAsync(
    String reservationId,
    String participantId,
  ) async {
    try {
      final updated = await ref
          .read(reservationRepositoryProvider)
          .removeParticipant(reservationId, participantId);
      if (updated != null) {
        state = [
          for (final r in state)
            if (r.id == reservationId) updated else r,
        ];
        return;
      }
    } on ApiException {
      if (ApiConfig.requireAuthOnStart) rethrow;
    } catch (_) {
      if (ApiConfig.requireAuthOnStart) rethrow;
    }
    state = [
      for (final r in state)
        if (r.id == reservationId)
          r.copyWith(
            participants:
                r.participants.where((p) => p.id != participantId).toList(),
          )
        else
          r,
    ];
  }

  final Map<String, String> _mockGuestPins = {};

  bool _isFatalGuestError(ApiException e) =>
      e.statusCode == 403 ||
      e.statusCode == 404 ||
      e.statusCode == 409 ||
      e.statusCode == 410 ||
      (ApiConfig.requireAuthOnStart &&
          e.statusCode != null &&
          e.statusCode! >= 400 &&
          e.statusCode! < 500);

  /// Returns the up-to-date participant list for the invited reservation.
  Future<List<Participant>> joinAsGuestAsync({
    required String token,
    required String nickname,
    required String pin,
  }) async {
    try {
      final result = await ref
          .read(reservationRepositoryProvider)
          .joinAsGuest(token: token, nickname: nickname, pin: pin);
      if (result != null) {
        final updated = result.reservation;
        if (updated.id.isNotEmpty) {
          state = [
            for (final r in state)
              if (r.id == updated.id) updated else r,
          ];
        }
        return result.participants;
      }
    } on ApiException catch (e) {
      if (_isFatalGuestError(e)) rethrow;
    } catch (_) {
      if (ApiConfig.requireAuthOnStart) rethrow;
    }
    final target = state.where((r) => r.inviteToken == token).firstOrNull;
    if (target == null) return const [];
    if (target.participants.any((p) => p.isGuest && p.name == nickname)) {
      throw const ApiException(
        message: '이미 사용 중인 닉네임입니다.',
        statusCode: 400,
      );
    }
    _mockGuestPins['$token|$nickname'] = pin;
    final withGuest = target.copyWith(
      participants: [
        ...target.participants,
        Participant(
          id: 'g-${DateTime.now().millisecondsSinceEpoch}',
          name: nickname,
          role: ParticipantRole.guest,
          invitedBy: target.hostName,
        ),
      ],
    );
    state = [
      for (final r in state)
        if (r.id == target.id) withGuest else r,
    ];
    return withGuest.participants;
  }

  Future<List<Participant>> cancelGuestAsync({
    required String token,
    required String nickname,
    required String pin,
  }) async {
    try {
      final list = await ref
          .read(reservationRepositoryProvider)
          .cancelGuest(token: token, nickname: nickname, pin: pin);
      if (list != null) {
        final target = state.where((r) => r.inviteToken == token).firstOrNull;
        if (target != null) {
          state = [
            for (final r in state)
              if (r.id == target.id) r.copyWith(participants: list) else r,
          ];
        }
        return list;
      }
    } on ApiException catch (e) {
      if (_isFatalGuestError(e)) rethrow;
    } catch (_) {
      if (ApiConfig.requireAuthOnStart) rethrow;
    }
    final target = state.where((r) => r.inviteToken == token).firstOrNull;
    if (target == null) return const [];
    if (_mockGuestPins['$token|$nickname'] != pin) {
      throw const ApiException(
        message: '닉네임 또는 PIN이 올바르지 않습니다.',
        statusCode: 403,
      );
    }
    _mockGuestPins.remove('$token|$nickname');
    final remaining = target.participants
        .where((p) => !(p.isGuest && p.name == nickname))
        .toList();
    state = [
      for (final r in state)
        if (r.id == target.id) r.copyWith(participants: remaining) else r,
    ];
    return remaining;
  }
}

final reservationsProvider =
    NotifierProvider<ReservationsNotifier, List<Reservation>>(
  ReservationsNotifier.new,
);

class GoodsNotifier extends Notifier<List<GoodsItem>> {
  @override
  List<GoodsItem> build() {
    if (ApiConfig.requireAuthOnStart) return const [];
    return const [
      GoodsItem(
        id: 'g-1',
        name: '독서 모임 나눔 도서',
        meetingTag: '가을 독서 모임 · 파티룸',
        giver: '김서윤',
        givenDate: '2026.11.14',
        receiver: '박지호',
        receivedDate: '미수령',
        description: '모임에서 함께 읽은 책을 나눔해요. 사진에서 책 상태를 확인해 주세요.',
        photoAssets: [
          'assets/images/event_book.png',
          'assets/images/event_study.png',
        ],
        isReceived: false,
      ),
    ];
  }

  void addGoods({
    required String name,
    required String giver,
    required String receiver,
    String? receiverUserId,
    List<GoodsReceiver>? receivers,
    required String description,
    List<String>? photoAssets,
  }) {
    final now = DateTime.now();
    final dateStr =
        '${now.year}.${now.month.toString().padLeft(2, '0')}.${now.day.toString().padLeft(2, '0')}';
    final tagged = receivers ?? const <GoodsReceiver>[];
    final cleanReceiver = tagged.isNotEmpty
        ? tagged.map((r) => r.nickname).join(', ')
        : receiver.trim().replaceFirst(RegExp(r'^@+'), '');
    final resolvedReceiverId =
        tagged.isNotEmpty ? tagged.first.id : receiverUserId;
    final cleanGiver = giver.trim().replaceFirst(RegExp(r'^@+'), '');
    final currentUser = ref.read(currentUserProvider);
    final resolvedCreatorId =
        (currentUser.id.isNotEmpty && cleanGiver == currentUser.name)
            ? currentUser.id
            : null;
    final item = GoodsItem(
      id: 'g-${now.millisecondsSinceEpoch}',
      name: name,
      meetingTag: '파티룸 · 굿즈대장',
      giver: giver,
      givenDate: dateStr,
      receiver: cleanReceiver,
      receiverUserId: resolvedReceiverId,
      receivers: tagged,
      createdById: resolvedCreatorId,
      createdAt: now.toIso8601String(),
      receivedDate: '미수령',
      description: description.isEmpty ? '사진에서 굿즈 상태를 확인해 주세요.' : description,
      photoAssets: photoAssets ?? const [],
    );
    state = [item, ...state];
  }

  void verifyReceipt(String id, {String? verificationPhotoAsset}) {
    final now = DateTime.now();
    final dateStr =
        '${now.year}.${now.month.toString().padLeft(2, '0')}.${now.day.toString().padLeft(2, '0')}';
    state = [
      for (final item in state)
        if (item.id == id)
          item.copyWith(
            isReceived: true,
            receivedDate: dateStr,
            verificationPhotoAsset:
                verificationPhotoAsset ?? 'assets/images/event_book.png',
          )
        else
          item,
    ];
  }

  Future<void> refreshFromApi() async {
    try {
      final items = await ref.read(goodsRepositoryProvider).fetchAll();
      if (items != null) {
        state = items;
      }
    } catch (_) {}
  }

  Future<void> createGoodsAsync({
    required String name,
    required String giver,
    required String receiver,
    String? receiverUserId,
    List<GoodsReceiver>? receivers,
    required String description,
    List<String>? photoAssets,
  }) async {
    final now = DateTime.now();
    final dateStr =
        '${now.year}.${now.month.toString().padLeft(2, '0')}.${now.day.toString().padLeft(2, '0')}';
    final tagged = receivers ?? const <GoodsReceiver>[];
    final cleanReceiver = tagged.isNotEmpty
        ? tagged.map((r) => r.nickname).join(', ')
        : receiver.trim().replaceFirst(RegExp(r'^@+'), '');
    try {
      final created = await ref.read(goodsRepositoryProvider).create(
            name: name,
            meetingTag: '파티룸 · 굿즈대장',
            giver: giver,
            givenDate: dateStr,
            receiver: cleanReceiver,
            receiverUserId: receiverUserId,
            receiverUserIds: tagged.map((r) => r.id).toList(),
            description: description.isEmpty ? '사진에서 굿즈 상태를 확인해 주세요.' : description,
            photoAssets: photoAssets,
          );
      if (created != null) {
        state = [created, ...state];
        return;
      }
    } on ApiException catch (e) {
      if (ApiConfig.requireAuthOnStart &&
          e.statusCode != null &&
          e.statusCode! >= 400 &&
          e.statusCode! < 500) {
        rethrow;
      }
    } catch (_) {}
    addGoods(
      name: name,
      giver: giver,
      receiver: cleanReceiver,
      receiverUserId: receiverUserId,
      receivers: receivers,
      description: description,
      photoAssets: photoAssets,
    );
  }

  Future<void> updateGoodsAsync(
    String id, {
    required String name,
    required String description,
    required List<GoodsReceiver> receivers,
    required List<String> photoAssets,
  }) async {
    try {
      final updated = await ref.read(goodsRepositoryProvider).update(
            id,
            name: name,
            description: description,
            receiverUserIds: receivers.map((r) => r.id).toList(),
            photoAssets: photoAssets,
          );
      if (updated != null) {
        state = [
          for (final item in state)
            if (item.id == id) updated else item,
        ];
        return;
      }
    } on ApiException catch (e) {
      if (ApiConfig.requireAuthOnStart &&
          e.statusCode != null &&
          e.statusCode! >= 400 &&
          e.statusCode! < 500) {
        rethrow;
      }
    } catch (_) {}
    final newIds = receivers.map((r) => r.id).toList()..sort();
    state = [
      for (final item in state)
        if (item.id == id)
          () {
            final oldIds = (item.receivers.isNotEmpty
                    ? item.receivers.map((r) => r.id).toList()
                    : [
                        if ((item.receiverUserId ?? '').isNotEmpty)
                          item.receiverUserId!,
                      ])
                ..sort();
            final receiversChanged = oldIds.length != newIds.length ||
                List.generate(oldIds.length, (i) => oldIds[i] != newIds[i])
                    .any((changed) => changed);
            return item.copyWith(
              name: name,
              description: description,
              receivers: receivers,
              photoAssets: photoAssets,
              isReceived: receiversChanged ? false : null,
              receivedDate: receiversChanged ? '미수령' : null,
              clearVerificationPhoto: receiversChanged,
            );
          }()
        else
          item,
    ];
  }

  Future<void> deleteGoodsAsync(String id) async {
    try {
      await ref.read(goodsRepositoryProvider).delete(id);
    } on ApiException catch (e) {
      if (ApiConfig.requireAuthOnStart &&
          e.statusCode != null &&
          e.statusCode! >= 400 &&
          e.statusCode! < 500) {
        rethrow;
      }
    } catch (_) {}
    state = [
      for (final item in state)
        if (item.id != id) item,
    ];
  }

  Future<void> verifyReceiptAsync(
    String id, {
    String? verificationPhotoAsset,
  }) async {
    try {
      final updated = await ref.read(goodsRepositoryProvider).verifyReceipt(
            id,
            verificationPhotoAsset: verificationPhotoAsset,
          );
      if (updated != null) {
        state = [
          for (final item in state)
            if (item.id == id) updated else item,
        ];
        return;
      }
    } on ApiException catch (e) {
      if (ApiConfig.requireAuthOnStart &&
          e.statusCode != null &&
          e.statusCode! >= 400 &&
          e.statusCode! < 500) {
        rethrow;
      }
    } catch (_) {}
    verifyReceipt(id, verificationPhotoAsset: verificationPhotoAsset);
  }
}

final goodsProvider = NotifierProvider<GoodsNotifier, List<GoodsItem>>(
  GoodsNotifier.new,
);

class TempUsesNotifier extends Notifier<List<TempUseItem>> {
  static List<TempUseItem> _sortTempUses(List<TempUseItem> items) {
    final sorted = [...items];
    sorted.sort((a, b) {
      final aDate = DateTime(a.date.year, a.date.month, a.date.day);
      final bDate = DateTime(b.date.year, b.date.month, b.date.day);
      final dateCmp = aDate.compareTo(bDate);
      if (dateCmp != 0) return dateCmp;

      final aTime = a.startTime;
      final bTime = b.startTime;
      if (aTime == null && bTime != null) return 1;
      if (aTime != null && bTime == null) return -1;
      if (aTime != null && bTime != null) {
        final timeCmp = aTime.compareTo(bTime);
        if (timeCmp != 0) return timeCmp;
      }

      final aId = int.tryParse(a.id);
      final bId = int.tryParse(b.id);
      if (aId != null && bId != null) return aId.compareTo(bId);
      return a.id.compareTo(b.id);
    });
    return sorted;
  }

  @override
  List<TempUseItem> build() {
    if (ApiConfig.requireAuthOnStart) return const [];
    return _sortTempUses([
      TempUseItem(
        id: 't-1',
        date: DateTime(2026, 11, 20),
        dateLabel: '11월 20일 (금) · 14:00 ~ 16:00 (2시간)',
        fullDateLabel: '2026년 11월 20일 (금)',
        purpose: '굿즈 정리와 포장',
        detailPurpose: '굿즈 정리와 포장을 위해 잠시 사용해요.',
        requester: '김서윤',
        createdAt: '2026.11.14',
        startTime: '14:00',
        endTime: '16:00',
        isCompleted: false,
      ),
      TempUseItem(
        id: 't-2',
        date: DateTime(2026, 11, 22),
        dateLabel: '11월 22일 (일) · 00:00 ~ 23:30 (23시간 30분)',
        fullDateLabel: '2026년 11월 22일 (일)',
        purpose: '소모임 회의 자료 준비',
        detailPurpose: '소모임 회의 자료 준비를 위해 잠시 사용해요.',
        requester: '박지호',
        createdAt: '2026.11.15',
        startTime: '00:00',
        endTime: '23:30',
        isCompleted: false,
      ),
      TempUseItem(
        id: 't-3',
        date: DateTime(2026, 11, 12),
        dateLabel: '11월 12일 (목) · 10:00 ~ 12:00 (2시간)',
        fullDateLabel: '2026년 11월 12일 (목)',
        purpose: '대관 전 공간 점검',
        detailPurpose: '대관 전 공간 점검을 진행했어요.',
        requester: '이은별',
        createdAt: '2026.11.10',
        startTime: '10:00',
        endTime: '12:00',
        isCompleted: true,
      ),
    ]);
  }

  String addTempUse({
    required DateTime date,
    required String detailPurpose,
    required String requester,
    String? startTime,
    String? endTime,
  }) {
    const weekdays = ['월', '화', '수', '목', '금', '토', '일'];
    final wd = weekdays[date.weekday - 1];
    final now = DateTime.now();
    final id = 't-${now.millisecondsSinceEpoch}';
    final shortPurpose = detailPurpose.length > 22
        ? '${detailPurpose.substring(0, 22)}...'
        : detailPurpose;
    final st = startTime ?? '00:00';
    final et = endTime ?? '23:30';
    final tempForLabel = TempUseItem(
      id: id,
      date: date,
      dateLabel: '',
      fullDateLabel: '',
      purpose: shortPurpose,
      detailPurpose: detailPurpose,
      requester: requester,
      createdAt: '',
      startTime: st,
      endTime: et,
    );
    final timeSuffix = tempForLabel.timeRangeLabel!;

    final item = TempUseItem(
      id: id,
      date: date,
      dateLabel: '${date.month}월 ${date.day}일 ($wd) · $timeSuffix',
      fullDateLabel: '${date.year}년 ${date.month}월 ${date.day}일 ($wd)',
      purpose: shortPurpose,
      detailPurpose: detailPurpose,
      requester: requester,
      createdAt:
          '${now.year}.${now.month.toString().padLeft(2, '0')}.${now.day.toString().padLeft(2, '0')}',
      startTime: startTime,
      endTime: endTime,
      isCompleted: false,
    );
    state = _sortTempUses([...state, item]);
    return id;
  }

  Future<void> refreshFromApi() async {
    try {
      final items = await ref.read(tempUseRepositoryProvider).fetchAll();
      if (items != null) {
        state = _sortTempUses(items);
      }
    } catch (_) {}
  }

  Future<String> createTempUseAsync({
    required DateTime date,
    required String detailPurpose,
    required String requester,
    String? startTime,
    String? endTime,
  }) async {
    try {
      final created = await ref.read(tempUseRepositoryProvider).create(
            date: date,
            detailPurpose: detailPurpose,
            requester: requester,
            startTime: startTime,
            endTime: endTime,
          );
      if (created != null) {
        state = _sortTempUses([...state, created]);
        return created.id;
      }
    } on ApiException catch (e) {
      if (ApiConfig.requireAuthOnStart &&
          e.statusCode != null &&
          e.statusCode! >= 400 &&
          e.statusCode! < 500) {
        rethrow;
      }
    } catch (_) {}
    return addTempUse(
      date: date,
      detailPurpose: detailPurpose,
      requester: requester,
      startTime: startTime,
      endTime: endTime,
    );
  }

  Future<void> updateTempUseAsync({
    required String id,
    required DateTime date,
    required String detailPurpose,
    required String startTime,
    required String endTime,
  }) async {
    try {
      if (ApiConfig.enableRemoteApi) {
        final updated = await ref.read(tempUseRepositoryProvider).update(
              id: id,
              date: date,
              detailPurpose: detailPurpose,
              startTime: startTime,
              endTime: endTime,
            );
        state = _sortTempUses([
          for (final item in state)
            if (item.id == id) updated else item,
        ]);
        return;
      }
    } on ApiException catch (e) {
      if (ApiConfig.requireAuthOnStart &&
          e.statusCode != null &&
          e.statusCode! >= 400 &&
          e.statusCode! < 500) {
        rethrow;
      }
    } catch (_) {}

    const weekdays = ['월', '화', '수', '목', '금', '토', '일'];
    final wd = weekdays[date.weekday - 1];
    final shortPurpose = detailPurpose.length > 22
        ? '${detailPurpose.substring(0, 22)}...'
        : detailPurpose;
    state = _sortTempUses([
      for (final item in state)
        if (item.id == id)
          item.copyWith(
            date: date,
            dateLabel: '${date.month}월 ${date.day}일 ($wd) · $startTime ~ $endTime',
            fullDateLabel: '${date.year}년 ${date.month}월 ${date.day}일 ($wd)',
            purpose: shortPurpose,
            detailPurpose: detailPurpose,
            startTime: startTime,
            endTime: endTime,
          )
        else
          item,
    ]);
  }

  Future<void> deleteTempUseAsync(String id) async {
    try {
      await ref.read(tempUseRepositoryProvider).delete(id);
    } on ApiException catch (e) {
      if (ApiConfig.requireAuthOnStart &&
          e.statusCode != null &&
          e.statusCode! >= 400 &&
          e.statusCode! < 500) {
        rethrow;
      }
    } catch (_) {}
    state = _sortTempUses([
      for (final item in state)
        if (item.id != id) item,
    ]);
  }
}

final tempUsesProvider = NotifierProvider<TempUsesNotifier, List<TempUseItem>>(
  TempUsesNotifier.new,
);

class MembersNotifier extends Notifier<List<MemberRecord>> {
  @override
  List<MemberRecord> build() {
    if (ApiConfig.requireAuthOnStart) return const [];
    return const [
      MemberRecord(
        id: 'm-1',
        name: '최하늘',
        email: 'haneul@example.com',
        role: UserRole.membership,
      ),
      MemberRecord(
        id: 'm-2',
        name: '박지호',
        email: 'jiho@example.com',
        role: UserRole.general,
      ),
      MemberRecord(
        id: 'm-3',
        name: '윤지민',
        email: 'jimin@example.com',
        role: UserRole.admin,
      ),
    ];
  }

  void toggleMembership(String id) {
    state = [
      for (final m in state)
        if (m.id == id && m.role != UserRole.admin)
          m.copyWith(
            role: m.role == UserRole.membership
                ? UserRole.general
                : UserRole.membership,
          )
        else
          m,
    ];
  }

  Future<void> refreshFromApi({String? search}) async {
    try {
      final items =
          await ref.read(adminRepositoryProvider).fetchMembers(search: search);
      if (items != null) {
        state = items;
      }
    } catch (_) {}
  }

  Future<void> toggleMembershipAsync(String id) async {
    final target = state.where((m) => m.id == id).firstOrNull;
    if (target != null && target.role != UserRole.admin) {
      final nextRole = target.role == UserRole.membership
          ? UserRole.general
          : UserRole.membership;
      try {
        final updated = await ref
            .read(adminRepositoryProvider)
            .updateMemberRole(id, nextRole);
        if (updated != null) {
          state = [
            for (final m in state)
              if (m.id == id) updated else m,
          ];
          return;
        }
      } catch (_) {}
    }
    toggleMembership(id);
  }

  void addMember({
    required String name,
    required String email,
  }) {
    final item = MemberRecord(
      id: 'm-${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      email: email,
      role: UserRole.general,
    );
    state = [...state, item];
  }

  Future<List<MentionUser>> searchMentionUsers(String query) async {
    final clean = query.trim().replaceFirst(RegExp(r'^@+'), '').trim();
    try {
      final remote =
          await ref.read(authRepositoryProvider).searchMentions(query: clean);
      if (remote != null) {
        return remote;
      }
    } catch (_) {}
    final lower = clean.toLowerCase();
    return state
        .where((m) => lower.isEmpty || m.name.toLowerCase().contains(lower))
        .map(
          (m) => MentionUser(
            id: m.id,
            nickname: m.name,
            handle: '@${m.name}',
            role: m.role,
          ),
        )
        .toList();
  }
}

final membersProvider = NotifierProvider<MembersNotifier, List<MemberRecord>>(
  MembersNotifier.new,
);

class SelectedNoticeIdNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String? id) => state = id;
}

final selectedNoticeIdProvider =
    NotifierProvider<SelectedNoticeIdNotifier, String?>(
  SelectedNoticeIdNotifier.new,
);

class NoticesNotifier extends Notifier<List<NoticeItem>> {
  static List<NoticeItem> _sortNotices(List<NoticeItem> items) {
    final sorted = [...items];
    sorted.sort((a, b) {
      if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
      final cmp = b.createdAt.compareTo(a.createdAt);
      if (cmp != 0) return cmp;
      final ai = int.tryParse(a.id);
      final bi = int.tryParse(b.id);
      if (ai != null && bi != null) return bi.compareTo(ai);
      return b.id.compareTo(a.id);
    });
    return sorted;
  }

  @override
  List<NoticeItem> build() {
    if (ApiConfig.requireAuthOnStart) return const [];
    return _sortNotices([
      NoticeItem(
        id: '1',
        title: '[필독] 파티룸 예약 및 취소 안내',
        content:
            '예약은 현재 시각 이후 날짜만 생성할 수 있으며, 시간대가 겹치는 중복 예약은 자동으로 차단됩니다.\n\n모임 종료 전까지 게스트 초대 링크로 비회원 친구도 초대할 수 있습니다.',
        category: NoticeCategory.reservation,
        isPinned: true,
        authorName: '윤지민',
        createdAt: DateTime(2026, 12, 20, 10, 0),
        updatedAt: DateTime(2026, 12, 20, 10, 0),
      ),
      NoticeItem(
        id: '2',
        title: '파티룸 이용 수칙 및 퇴실 정리 안내',
        content:
            '1. 이용 후 쓰레기는 분리수거함에 정리해주세요.\n2. 냉난방기 및 조명 전원을 반드시 꺼주세요.\n3. 실내 흡연 및 과도한 소음은 삼가주세요.',
        category: NoticeCategory.rules,
        isPinned: false,
        authorName: '윤지민',
        createdAt: DateTime(2026, 12, 18, 14, 30),
        updatedAt: DateTime(2026, 12, 18, 14, 30),
      ),
      NoticeItem(
        id: '3',
        title: '빔프로젝터 및 음향 장비 사용 안내',
        content:
            '빔프로젝터 HDMI 케이블은 거실 서랍에 비치되어 있습니다.\n사용 후 리모컨과 케이블을 원위치에 보관해주세요.',
        category: NoticeCategory.facility,
        isPinned: false,
        authorName: '윤지민',
        createdAt: DateTime(2026, 12, 15, 9, 15),
        updatedAt: DateTime(2026, 12, 15, 9, 15),
      ),
    ]);
  }

  Future<void> refreshFromApi() async {
    try {
      final items = await ref.read(noticeRepositoryProvider).fetchAll();
      if (items != null) {
        state = _sortNotices(items);
      }
    } catch (_) {}
  }

  Future<NoticeItem?> fetchDetailAsync(String id) async {
    try {
      final detail = await ref.read(noticeRepositoryProvider).fetchDetail(id);
      if (detail != null) {
        final exists = state.any((n) => n.id == detail.id);
        state = _sortNotices(
          exists
              ? [
                  for (final n in state)
                    if (n.id == detail.id) detail else n,
                ]
              : [detail, ...state],
        );
        return detail;
      }
    } catch (_) {}
    return state.where((n) => n.id == id).firstOrNull;
  }

  Future<NoticeItem> createNoticeAsync({
    required String title,
    required String content,
    required NoticeCategory category,
    required bool isPinned,
    List<String> photoAssets = const [],
  }) async {
    try {
      final created = await ref.read(noticeRepositoryProvider).create(
            title: title,
            content: content,
            category: category,
            isPinned: isPinned,
            photoAssets: photoAssets,
          );
      if (created != null) {
        state = _sortNotices([created, ...state]);
        return created;
      }
    } on ApiException catch (e) {
      if (ApiConfig.requireAuthOnStart &&
          e.statusCode != null &&
          e.statusCode! >= 400 &&
          e.statusCode! < 500) {
        rethrow;
      }
    } catch (_) {
      if (ApiConfig.requireAuthOnStart) rethrow;
    }
    final now = DateTime.now();
    final me = ref.read(currentUserProvider);
    final local = NoticeItem(
      id: '${now.millisecondsSinceEpoch}',
      title: title,
      content: content,
      category: category,
      isPinned: isPinned,
      photoAssets: photoAssets,
      authorId: me.id,
      authorName: me.name.trim().isNotEmpty ? me.name.trim() : '운영자',
      createdAt: now,
      updatedAt: now,
    );
    state = _sortNotices([local, ...state]);
    return local;
  }

  Future<NoticeItem> updateNoticeAsync(
    String id, {
    String? title,
    String? content,
    NoticeCategory? category,
    bool? isPinned,
    List<String>? photoAssets,
  }) async {
    try {
      final updated = await ref.read(noticeRepositoryProvider).update(
            id,
            title: title,
            content: content,
            category: category,
            isPinned: isPinned,
            photoAssets: photoAssets,
          );
      if (updated != null) {
        state = _sortNotices([
          for (final n in state)
            if (n.id == id) updated else n,
        ]);
        return updated;
      }
    } on ApiException catch (e) {
      if (ApiConfig.requireAuthOnStart &&
          e.statusCode != null &&
          e.statusCode! >= 400 &&
          e.statusCode! < 500) {
        rethrow;
      }
    } catch (_) {
      if (ApiConfig.requireAuthOnStart) rethrow;
    }
    final current = state.firstWhere((n) => n.id == id);
    final patched = current.copyWith(
      title: title,
      content: content,
      category: category,
      isPinned: isPinned,
      photoAssets: photoAssets,
      updatedAt: DateTime.now(),
    );
    state = _sortNotices([
      for (final n in state)
        if (n.id == id) patched else n,
    ]);
    return patched;
  }

  Future<void> deleteNoticeAsync(String id) async {
    try {
      await ref.read(noticeRepositoryProvider).delete(id);
    } on ApiException catch (e) {
      if (ApiConfig.requireAuthOnStart &&
          e.statusCode != null &&
          e.statusCode! >= 400 &&
          e.statusCode! < 500) {
        rethrow;
      }
    } catch (_) {
      if (ApiConfig.requireAuthOnStart) rethrow;
    }
    state = state.where((n) => n.id != id).toList();
    if (ref.read(selectedNoticeIdProvider) == id) {
      ref.read(selectedNoticeIdProvider.notifier).select(null);
    }
  }
}

final noticesProvider = NotifierProvider<NoticesNotifier, List<NoticeItem>>(
  NoticesNotifier.new,
);
