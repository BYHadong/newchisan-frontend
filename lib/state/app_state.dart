import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';

class RoleNotifier extends Notifier<UserRole> {
  @override
  UserRole build() => UserRole.membership;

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
  List<Reservation> build() => const [
        Reservation(
          id: 'res-1',
          dateLabel: '11월 14일 (토)  ·  14:00',
          title: '가을 독서 모임',
          description: '함께 읽은 책에 대해 편하게 이야기해요.',
          hostName: '김민수',
          maxParticipants: 10,
          accentColor: Color(0xFFAC2550),
          icon: Icons.menu_book_rounded,
          inviteToken: 'autumn-book-1114',
          participants: [
            Participant(id: 'p-1', name: '김민수 (주최자)'),
            Participant(id: 'p-2', name: '이지은'),
            Participant(id: 'p-3', name: '게스트_하늘', isGuest: true, invitedBy: '이지은'),
          ],
        ),
        Reservation(
          id: 'res-2',
          dateLabel: '11월 14일 (토)  ·  19:00',
          title: '저녁 러닝 크루',
          description: '가벼운 페이스로 함께 달려요.',
          hostName: '박서준',
          maxParticipants: 12,
          accentColor: Color(0xFF242941),
          icon: Icons.directions_run_rounded,
          inviteToken: 'evening-run-1114',
          participants: [
            Participant(id: 'p-4', name: '박서준 (주최자)'),
            Participant(id: 'p-5', name: '최유리'),
          ],
        ),
        Reservation(
          id: 'res-3',
          dateLabel: '11월 18일 (수)  ·  20:00',
          title: '수요 스터디',
          description: '각자 할 일을 가져와 조용히 집중해요.',
          hostName: '정우성',
          maxParticipants: 8,
          accentColor: Color(0xFF4F5D75),
          icon: Icons.laptop_mac_rounded,
          inviteToken: 'wed-study-1118',
          participants: [
            Participant(id: 'p-6', name: '정우성 (주최자)'),
          ],
        ),
        Reservation(
          id: 'res-4',
          dateLabel: '11월 21일 (토)  ·  15:00',
          title: '커피 테이스팅',
          description: '원두별 향과 맛을 비교해요.',
          hostName: '한소희',
          maxParticipants: 8,
          accentColor: Color(0xFF7F4F24),
          icon: Icons.coffee_rounded,
          inviteToken: 'coffee-taste-1121',
          participants: [
            Participant(id: 'p-7', name: '한소희 (주최자)'),
            Participant(id: 'p-8', name: '강동원'),
            Participant(id: 'p-9', name: '게스트_모카', isGuest: true, invitedBy: '한소희'),
          ],
        ),
        Reservation(
          id: 'res-5',
          dateLabel: '11월 24일 (화)  ·  19:30',
          title: '영화 이야기',
          description: '한 편의 영화에서 기억에 남은 장면을 나눠요.',
          hostName: '이도현',
          maxParticipants: 10,
          accentColor: Color(0xFF5E548E),
          icon: Icons.movie_creation_outlined,
          inviteToken: 'movie-talk-1124',
          participants: [
            Participant(id: 'p-10', name: '이도현 (주최자)'),
            Participant(id: 'p-11', name: '송혜교'),
          ],
        ),
        Reservation(
          id: 'res-6',
          dateLabel: '11월 27일 (금)  ·  17:00',
          title: '주말 사진 산책',
          description: '동네 골목을 걸으며 필름 사진을 찍어요.',
          hostName: '김태리',
          maxParticipants: 6,
          accentColor: Color(0xFF2A9D8F),
          icon: Icons.camera_alt_outlined,
          inviteToken: 'photo-walk-1127',
          participants: [
            Participant(id: 'p-12', name: '김태리 (주최자)'),
          ],
        ),
      ];

  void createReservation({
    required String title,
    required String dateLabel,
    required String description,
    required int maxParticipants,
    required String hostName,
  }) {
    final id = 'res-${DateTime.now().millisecondsSinceEpoch}';
    final created = Reservation(
      id: id,
      dateLabel: dateLabel,
      title: title,
      description: description,
      hostName: hostName,
      maxParticipants: maxParticipants,
      accentColor: const Color(0xFFAC2550),
      icon: Icons.celebration_outlined,
      inviteToken: 'invite-$id',
      participants: [
        Participant(id: 'p-host-$id', name: '$hostName (주최자)'),
      ],
    );
    state = [created, ...state];
  }

  void toggleJoin(String reservationId, String memberName) {
    state = [
      for (final res in state)
        if (res.id == reservationId)
          _toggleMember(res, memberName)
        else
          res,
    ];
  }

  Reservation _toggleMember(Reservation res, String memberName) {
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
                isGuest: true,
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
}

final reservationsProvider =
    NotifierProvider<ReservationsNotifier, List<Reservation>>(
  ReservationsNotifier.new,
);

class GoodsNotifier extends Notifier<List<GoodsItem>> {
  @override
  List<GoodsItem> build() => const [
        GoodsItem(
          id: 'g-1',
          name: '홀로라이브 아크릴 스탠드',
          giver: '김민수',
          receiver: '이지은',
          dateLabel: '11월 14일 (토)',
          memo: '파티룸 수납장 2번 칸 보관 중',
          isReceived: false,
        ),
        GoodsItem(
          id: 'g-2',
          name: '한정판 포토카드 세트',
          giver: '박서준',
          receiver: '최유리',
          dateLabel: '11월 10일 (화)',
          memo: '현장 직접 전달 완료',
          isReceived: true,
          verifiedAt: '11월 10일 20:15',
        ),
      ];

  void addGoods({
    required String name,
    required String giver,
    required String receiver,
    required String memo,
  }) {
    final item = GoodsItem(
      id: 'g-${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      giver: giver,
      receiver: receiver,
      dateLabel: '오늘',
      memo: memo,
    );
    state = [item, ...state];
  }

  void verifyReceipt(String id) {
    state = [
      for (final item in state)
        if (item.id == id)
          item.copyWith(isReceived: true, verifiedAt: '방금 전')
        else
          item,
    ];
  }
}

final goodsProvider = NotifierProvider<GoodsNotifier, List<GoodsItem>>(
  GoodsNotifier.new,
);

class MembersNotifier extends Notifier<List<MemberRecord>> {
  @override
  List<MemberRecord> build() => const [
        MemberRecord(
          id: 'm-1',
          name: '운영자',
          email: 'admin@newchisan.kr',
          role: UserRole.admin,
        ),
        MemberRecord(
          id: 'm-2',
          name: '김민수',
          email: 'minsu@newchisan.kr',
          role: UserRole.membership,
        ),
        MemberRecord(
          id: 'm-3',
          name: '이지은',
          email: 'jieun@newchisan.kr',
          role: UserRole.general,
        ),
      ];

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
}

final membersProvider = NotifierProvider<MembersNotifier, List<MemberRecord>>(
  MembersNotifier.new,
);
