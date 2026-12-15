enum UserRole {
  admin('운영자'),
  membership('멤버십'),
  general('일반');

  const UserRole(this.label);
  final String label;
}

enum ParticipantRole {
  membership('멤버십'),
  general('일반'),
  guest('게스트');

  const ParticipantRole(this.label);
  final String label;
}

class Participant {
  const Participant({
    required this.id,
    required this.name,
    this.role = ParticipantRole.general,
    this.isHost = false,
    this.invitedBy,
  });

  final String id;
  final String name;
  final ParticipantRole role;
  final bool isHost;
  final String? invitedBy;

  bool get isGuest => role == ParticipantRole.guest;
}

class Reservation {
  const Reservation({
    required this.id,
    required this.dateLabel,
    required this.fullDateTimeLabel,
    required this.startDate,
    required this.title,
    required this.description,
    required this.notice,
    required this.hostName,
    this.maxParticipants = 12,
    this.status = '모집 중',
    required this.imageAsset,
    required this.participants,
    required this.inviteToken,
  });

  final String id;
  final String dateLabel;
  final String fullDateTimeLabel;
  final DateTime startDate;
  final String title;
  final String description;
  final String notice;
  final String hostName;
  final int maxParticipants;
  final String status;
  final String imageAsset;
  final List<Participant> participants;
  final String inviteToken;

  Reservation copyWith({
    String? id,
    String? dateLabel,
    String? fullDateTimeLabel,
    DateTime? startDate,
    String? title,
    String? description,
    String? notice,
    String? hostName,
    int? maxParticipants,
    String? status,
    String? imageAsset,
    List<Participant>? participants,
    String? inviteToken,
  }) {
    return Reservation(
      id: id ?? this.id,
      dateLabel: dateLabel ?? this.dateLabel,
      fullDateTimeLabel: fullDateTimeLabel ?? this.fullDateTimeLabel,
      startDate: startDate ?? this.startDate,
      title: title ?? this.title,
      description: description ?? this.description,
      notice: notice ?? this.notice,
      hostName: hostName ?? this.hostName,
      maxParticipants: maxParticipants ?? this.maxParticipants,
      status: status ?? this.status,
      imageAsset: imageAsset ?? this.imageAsset,
      participants: participants ?? this.participants,
      inviteToken: inviteToken ?? this.inviteToken,
    );
  }
}

class GoodsItem {
  const GoodsItem({
    required this.id,
    required this.name,
    required this.meetingTag,
    required this.giver,
    required this.givenDate,
    required this.receiver,
    required this.receivedDate,
    required this.description,
    required this.photoAssets,
    this.verificationPhotoAsset,
    this.isReceived = false,
  });

  final String id;
  final String name;
  final String meetingTag;
  final String giver;
  final String givenDate;
  final String receiver;
  final String receivedDate;
  final String description;
  final List<String> photoAssets;
  final String? verificationPhotoAsset;
  final bool isReceived;

  GoodsItem copyWith({
    String? receivedDate,
    String? verificationPhotoAsset,
    bool? isReceived,
  }) {
    return GoodsItem(
      id: id,
      name: name,
      meetingTag: meetingTag,
      giver: giver,
      givenDate: givenDate,
      receiver: receiver,
      receivedDate: receivedDate ?? this.receivedDate,
      description: description,
      photoAssets: photoAssets,
      verificationPhotoAsset:
          verificationPhotoAsset ?? this.verificationPhotoAsset,
      isReceived: isReceived ?? this.isReceived,
    );
  }
}

class TempUseItem {
  const TempUseItem({
    required this.id,
    required this.date,
    required this.dateLabel,
    required this.fullDateLabel,
    required this.purpose,
    required this.detailPurpose,
    required this.requester,
    required this.createdAt,
    this.isCompleted = false,
  });

  final String id;
  final DateTime date;
  final String dateLabel;
  final String fullDateLabel;
  final String purpose;
  final String detailPurpose;
  final String requester;
  final String createdAt;
  final bool isCompleted;
}

class MemberRecord {
  const MemberRecord({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
  });

  final String id;
  final String name;
  final String email;
  final UserRole role;

  MemberRecord copyWith({UserRole? role}) {
    return MemberRecord(
      id: id,
      name: name,
      email: email,
      role: role ?? this.role,
    );
  }
}

const kEventPhotoPresets = <({String label, String asset})>[
  (label: '독서 모임', asset: 'assets/images/event_book.png'),
  (label: '저녁 러닝', asset: 'assets/images/event_running.png'),
  (label: '스터디', asset: 'assets/images/event_study.png'),
  (label: '커피', asset: 'assets/images/event_coffee.png'),
  (label: '영화', asset: 'assets/images/event_movie.png'),
  (label: '사진 산책', asset: 'assets/images/event_photo.png'),
];
