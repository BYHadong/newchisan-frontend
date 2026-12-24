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
    this.userId,
    required this.name,
    this.role = ParticipantRole.general,
    this.isHost = false,
    this.invitedBy,
  });

  final String id;
  final String? userId;
  final String name;
  final ParticipantRole role;
  final bool isHost;
  final String? invitedBy;

  bool get isGuest => role == ParticipantRole.guest;

  factory Participant.fromJson(Map<String, dynamic> json) {
    final typeStr = (json['participant_type'] ?? 'MEMBER').toString();
    final role = (typeStr == 'GUEST' || json['is_guest'] == true)
        ? ParticipantRole.guest
        : (json['is_membership'] == true
            ? ParticipantRole.membership
            : ParticipantRole.general);
    return Participant(
      id: (json['id'] ?? '').toString(),
      userId: json['user_id']?.toString(),
      name: (json['nickname'] ??
              json['guest_nickname'] ??
              json['user_nickname'] ??
              json['name'] ??
              '')
          .toString(),
      role: role,
      isHost: json['is_host'] == true,
      invitedBy: json['invited_by_name']?.toString(),
    );
  }
}

class Reservation {
  const Reservation({
    required this.id,
    required this.dateLabel,
    required this.fullDateTimeLabel,
    required this.startDate,
    this.endDate,
    required this.title,
    required this.description,
    required this.notice,
    required this.hostName,
    this.hostId,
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
  final DateTime? endDate;
  final String title;
  final String description;
  final String notice;
  final String hostName;
  final String? hostId;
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
    DateTime? endDate,
    String? title,
    String? description,
    String? notice,
    String? hostName,
    String? hostId,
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
      endDate: endDate ?? this.endDate,
      title: title ?? this.title,
      description: description ?? this.description,
      notice: notice ?? this.notice,
      hostName: hostName ?? this.hostName,
      hostId: hostId ?? this.hostId,
      maxParticipants: maxParticipants ?? this.maxParticipants,
      status: status ?? this.status,
      imageAsset: imageAsset ?? this.imageAsset,
      participants: participants ?? this.participants,
      inviteToken: inviteToken ?? this.inviteToken,
    );
  }

  factory Reservation.fromJson(Map<String, dynamic> json) {
    final start = DateTime.tryParse(json['start_at']?.toString() ?? '') ??
        DateTime(2026, 11, 14, 14, 0);
    final end = DateTime.tryParse(json['end_at']?.toString() ?? '');
    return Reservation(
      id: (json['id'] ?? '').toString(),
      dateLabel: (json['date_label'] ?? '').toString(),
      fullDateTimeLabel: (json['full_date_time_label'] ?? '').toString(),
      startDate: start,
      endDate: end,
      title: (json['title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      notice: (json['notice'] ?? '').toString(),
      hostName: (json['host_name'] ?? '').toString(),
      hostId: json['host_id']?.toString(),
      maxParticipants: (json['max_participants'] as num?)?.toInt() ?? 10,
      status: (json['status'] ?? '모집 중').toString(),
      imageAsset:
          (json['image_asset'] ?? 'assets/images/event_book.png').toString(),
      participants: (json['participants'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(Participant.fromJson)
          .toList(),
      inviteToken: (json['invite_token'] ?? '').toString(),
    );
  }
}

class InviteLink {
  const InviteLink({required this.token, this.expiresAt});

  final String token;
  final DateTime? expiresAt;
}

class InviteDetails {
  const InviteDetails({
    required this.token,
    required this.inviterName,
    required this.reservation,
    this.participants = const [],
    this.expiresAt,
    this.isExpired = false,
  });

  final String token;
  final String inviterName;
  final Reservation reservation;
  final List<Participant> participants;
  final DateTime? expiresAt;
  final bool isExpired;

  factory InviteDetails.fromJson(Map<String, dynamic> json) {
    final reservationJson = json['reservation'] is Map<String, dynamic>
        ? json['reservation'] as Map<String, dynamic>
        : <String, dynamic>{};
    final reservation = Reservation.fromJson(reservationJson);
    final rawParticipants = json['participants'] is List
        ? (json['participants'] as List<dynamic>)
            .whereType<Map<String, dynamic>>()
            .map(Participant.fromJson)
            .toList()
        : reservation.participants;
    return InviteDetails(
      token: (json['token'] ?? '').toString(),
      inviterName: (json['inviter_name'] ?? '').toString(),
      reservation: reservation,
      participants: rawParticipants,
      expiresAt: DateTime.tryParse(json['expires_at']?.toString() ?? '')
          ?.toLocal(),
      isExpired: json['is_expired'] == true,
    );
  }
}

class MentionUser {
  const MentionUser({
    required this.id,
    required this.nickname,
    required this.handle,
    required this.role,
  });

  final String id;
  final String nickname;
  final String handle;
  final UserRole role;

  factory MentionUser.fromJson(Map<String, dynamic> json) {
    final roleStr = (json['role'] ?? 'GENERAL').toString().toUpperCase();
    final role = switch (roleStr) {
      'ADMIN' => UserRole.admin,
      'MEMBERSHIP' => UserRole.membership,
      _ => UserRole.general,
    };
    final nick = (json['nickname'] ?? '').toString();
    return MentionUser(
      id: (json['id'] ?? '').toString(),
      nickname: nick,
      handle: (json['handle'] ?? '@$nick').toString(),
      role: role,
    );
  }
}

class GoodsReceiver {
  const GoodsReceiver({required this.id, required this.nickname});

  final String id;
  final String nickname;

  String get handle => '@$nickname';
}

class GoodsItem {
  const GoodsItem({
    required this.id,
    required this.name,
    required this.meetingTag,
    required this.giver,
    required this.givenDate,
    required this.receiver,
    this.receiverUserId,
    this.receivers = const [],
    this.createdById,
    this.createdAt,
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
  final String? receiverUserId;
  final List<GoodsReceiver> receivers;
  final String? createdById;
  final String? createdAt;
  final String receivedDate;
  final String description;
  final List<String> photoAssets;
  final String? verificationPhotoAsset;
  final bool isReceived;

  List<String> get receiverNames {
    if (receivers.isNotEmpty) return receivers.map((r) => r.nickname).toList();
    return receiver
        .split(',')
        .map((e) => e.trim().replaceFirst(RegExp(r'^@+'), '').trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  String get receiverHandle {
    final names = receiverNames;
    return names.isEmpty ? '-' : names.map((n) => '@$n').join(', ');
  }

  bool isReceiverUser(String userId, String nickname) {
    if (receivers.isNotEmpty) {
      return receivers.any((r) => r.id == userId);
    }
    final single = receiverUserId?.trim() ?? '';
    if (single.isNotEmpty) return single == userId;
    final clean = nickname.trim().replaceFirst(RegExp(r'^@+'), '');
    return clean.isNotEmpty && receiverNames.contains(clean);
  }

  String get giverHandle {
    final clean = giver.trim().replaceFirst(RegExp(r'^@+'), '');
    return clean.isEmpty ? '-' : '@$clean';
  }

  String get coverPhoto => photoAssets.isNotEmpty ? photoAssets.first : '';

  GoodsItem copyWith({
    String? name,
    String? description,
    List<String>? photoAssets,
    List<GoodsReceiver>? receivers,
    String? receivedDate,
    String? verificationPhotoAsset,
    bool? isReceived,
  }) {
    final nextReceivers = receivers ?? this.receivers;
    return GoodsItem(
      id: id,
      name: name ?? this.name,
      meetingTag: meetingTag,
      giver: giver,
      givenDate: givenDate,
      receiver: receivers == null
          ? receiver
          : nextReceivers.map((r) => r.nickname).join(', '),
      receiverUserId: receivers == null
          ? receiverUserId
          : (nextReceivers.isEmpty ? null : nextReceivers.first.id),
      receivers: nextReceivers,
      createdById: createdById,
      createdAt: createdAt,
      receivedDate: receivedDate ?? this.receivedDate,
      description: description ?? this.description,
      photoAssets: photoAssets ?? this.photoAssets,
      verificationPhotoAsset:
          verificationPhotoAsset ?? this.verificationPhotoAsset,
      isReceived: isReceived ?? this.isReceived,
    );
  }

  factory GoodsItem.fromJson(Map<String, dynamic> json) {
    return GoodsItem(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      meetingTag: (json['meeting_tag'] ?? '').toString(),
      giver: (json['giver'] ?? '').toString(),
      givenDate: (json['given_date'] ?? '').toString(),
      receiver: (json['receiver'] ?? '').toString(),
      receiverUserId: json['receiver_user_id']?.toString(),
      receivers: (json['receivers'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map((r) => GoodsReceiver(
                id: (r['id'] ?? '').toString(),
                nickname: (r['nickname'] ?? '').toString(),
              ))
          .toList(),
      createdById: (json['created_by_id'] ?? json['createdById'])?.toString(),
      createdAt: (json['created_at'] ?? json['createdAt'])?.toString(),
      receivedDate: (json['received_date'] ?? '미수령').toString(),
      description: (json['description'] ?? '').toString(),
      photoAssets: (json['photo_assets'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      verificationPhotoAsset: json['verification_photo_asset']?.toString(),
      isReceived: json['is_received'] == true,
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
    this.startTime,
    this.endTime,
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
  final String? startTime;
  final String? endTime;
  final bool isCompleted;

  String? get timeRangeLabel {
    if (startTime != null && endTime != null) {
      return '$startTime–$endTime';
    }
    return startTime ?? endTime;
  }

  String get displayDateLabel {
    final range = timeRangeLabel;
    if (range != null && !dateLabel.contains(range)) {
      const weekdays = ['월', '화', '수', '목', '금', '토', '일'];
      final wd = weekdays[date.weekday - 1];
      return '${date.month}월 ${date.day}일 ($wd) · $range';
    }
    return dateLabel;
  }

  static String? _normalizeTime(dynamic raw) {
    if (raw == null) return null;
    final s = raw.toString().trim();
    if (s.isEmpty) return null;
    final parts = s.split(':');
    if (parts.length >= 2) {
      return '${parts[0].padLeft(2, '0')}:${parts[1].padLeft(2, '0')}';
    }
    return s;
  }

  factory TempUseItem.fromJson(Map<String, dynamic> json) {
    final dt = DateTime.tryParse(
          (json['use_date'] ?? json['date'])?.toString() ?? '',
        ) ??
        DateTime(2026, 11, 20);
    return TempUseItem(
      id: (json['id'] ?? '').toString(),
      date: dt,
      dateLabel: (json['date_label'] ?? '').toString(),
      fullDateLabel: (json['full_date_label'] ?? '').toString(),
      purpose: (json['purpose'] ?? '').toString(),
      detailPurpose: (json['detail_purpose'] ?? '').toString(),
      requester: (json['requester'] ?? '').toString(),
      createdAt: (json['created_at'] ?? '').toString(),
      startTime: _normalizeTime(json['start_time'] ?? json['startTime']),
      endTime: _normalizeTime(json['end_time'] ?? json['endTime']),
      isCompleted: json['is_completed'] == true,
    );
  }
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

  factory MemberRecord.fromJson(Map<String, dynamic> json) {
    final roleStr = (json['role'] ?? 'GENERAL').toString().toUpperCase();
    final role = switch (roleStr) {
      'ADMIN' => UserRole.admin,
      'MEMBERSHIP' => UserRole.membership,
      _ => UserRole.general,
    };
    return MemberRecord(
      id: (json['id'] ?? '').toString(),
      name: (json['nickname'] ?? json['name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      role: role,
    );
  }
}

class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.isLoggedIn = true,
  });

  const AppUser.guest()
      : id = '',
        name = '게스트',
        email = '',
        role = UserRole.general,
        isLoggedIn = false;

  final String id;
  final String name;
  final String email;
  final UserRole role;
  final bool isLoggedIn;

  AppUser copyWith({
    String? id,
    String? name,
    String? email,
    UserRole? role,
    bool? isLoggedIn,
  }) {
    return AppUser(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      isLoggedIn: isLoggedIn ?? this.isLoggedIn,
    );
  }

  factory AppUser.fromJson(Map<String, dynamic> json) {
    final roleStr = (json['role'] ?? 'GENERAL').toString().toUpperCase();
    final role = switch (roleStr) {
      'ADMIN' => UserRole.admin,
      'MEMBERSHIP' => UserRole.membership,
      _ => UserRole.general,
    };
    return AppUser(
      id: (json['id'] ?? '').toString(),
      name: (json['nickname'] ?? json['name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      role: role,
      isLoggedIn: true,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'nickname': name,
        'email': email,
        'role': role.name.toUpperCase(),
      };
}
