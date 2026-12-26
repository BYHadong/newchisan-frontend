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

String formatDurationKo(Duration d) {
  final totalMinutes = d.inMinutes;
  if (totalMinutes <= 0) return '';
  final hours = totalMinutes ~/ 60;
  final minutes = totalMinutes % 60;
  if (hours > 0 && minutes > 0) return '$hours시간 $minutes분';
  if (hours > 0) return '$hours시간';
  return '$minutes분';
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
    this.isRecruitmentClosed = false,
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
  final bool isRecruitmentClosed;
  final String imageAsset;
  final List<Participant> participants;
  final String inviteToken;

  bool get isClosed =>
      isRecruitmentClosed ||
      status.contains('마감') ||
      participants.length >= maxParticipants;

  String get effectiveStatusLabel =>
      status == '취소됨' ? '취소됨' : (isClosed ? '모집 마감' : '모집 중');

  String get scheduleDateLabel {
    final end = endDate;
    if (end == null || !end.isAfter(startDate)) return dateLabel;
    return _formatScheduleRange(startDate.toLocal(), end.toLocal(), includeYear: false);
  }

  String get fullScheduleDateTimeLabel {
    final end = endDate;
    if (end == null || !end.isAfter(startDate)) return fullDateTimeLabel;
    return _formatScheduleRange(startDate.toLocal(), end.toLocal(), includeYear: true);
  }

  bool occursOnDay(DateTime day) {
    final dayStart = DateTime(day.year, day.month, day.day);
    final dayEnd = dayStart.add(const Duration(days: 1));
    final localStart = startDate.toLocal();
    final end = endDate;
    if (end != null && end.isAfter(startDate)) {
      final localEnd = end.toLocal();
      return localStart.isBefore(dayEnd) && localEnd.isAfter(dayStart);
    }
    return localStart.year == day.year &&
        localStart.month == day.month &&
        localStart.day == day.day;
  }

  static String _formatScheduleRange(
    DateTime startLocal,
    DateTime endLocal, {
    required bool includeYear,
  }) {
    const weekdays = ['월', '화', '수', '목', '금', '토', '일'];
    final wd = weekdays[startLocal.weekday - 1];
    String hhmm(DateTime dt) =>
        '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';

    final startDay = DateTime(startLocal.year, startLocal.month, startLocal.day);
    final endDay = DateTime(endLocal.year, endLocal.month, endLocal.day);
    final dayDiff = endDay.difference(startDay).inDays;

    final dur = formatDurationKo(endLocal.difference(startLocal));
    final durSuffix = dur.isNotEmpty ? ' ($dur)' : '';
    final yearPrefix = includeYear ? '${startLocal.year}년 ' : '';
    final datePrefix =
        '$yearPrefix${startLocal.month}월 ${startLocal.day}일 ($wd) · ';

    if (dayDiff == 0) {
      return '$datePrefix${hhmm(startLocal)} ~ ${hhmm(endLocal)}$durSuffix';
    }
    if (dayDiff == 1) {
      return '$datePrefix${hhmm(startLocal)} ~ 익일 ${hhmm(endLocal)}$durSuffix';
    }
    return '$datePrefix${hhmm(startLocal)} ~ ${endLocal.month}월 ${endLocal.day}일 ${hhmm(endLocal)}$durSuffix';
  }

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
    bool? isRecruitmentClosed,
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
      isRecruitmentClosed: isRecruitmentClosed ?? this.isRecruitmentClosed,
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
      isRecruitmentClosed: json['is_recruitment_closed'] == true ||
          json['isRecruitmentClosed'] == true,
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
    bool? canRegister,
  }) : canRegister = canRegister ?? !isExpired;

  final String token;
  final String inviterName;
  final Reservation reservation;
  final List<Participant> participants;
  final DateTime? expiresAt;
  final bool isExpired;
  final bool canRegister;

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
      canRegister: json['can_register'] is bool
          ? json['can_register'] as bool
          : json['is_expired'] != true,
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
    bool clearVerificationPhoto = false,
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
      verificationPhotoAsset: clearVerificationPhoto
          ? null
          : (verificationPhotoAsset ?? this.verificationPhotoAsset),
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

enum TempUseStatus {
  upcoming('UPCOMING', '예정'),
  inProgress('IN_PROGRESS', '사용 중'),
  completed('COMPLETED', '사용 완료');

  const TempUseStatus(this.code, this.label);
  final String code;
  final String label;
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
    this.createdById,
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
  final String? createdById;
  final String? startTime;
  final String? endTime;
  final bool isCompleted;

  TempUseStatus effectiveStatusAt([DateTime? now]) {
    if (isCompleted) return TempUseStatus.completed;
    final refNow = now ?? DateTime.now();

    (int, int) parseHm(String? raw, int defH, int defM) {
      if (raw == null) return (defH, defM);
      final parts = raw.split(':');
      if (parts.length < 2) return (defH, defM);
      final h = int.tryParse(parts[0]) ?? defH;
      final m = int.tryParse(parts[1]) ?? defM;
      return (h, m);
    }

    final (sH, sM) = parseHm(startTime, 0, 0);
    final startDt = DateTime(date.year, date.month, date.day, sH, sM);

    final DateTime endDt;
    if (endTime == null) {
      endDt = DateTime(date.year, date.month, date.day, 23, 59, 59);
    } else {
      final (eH, eM) = parseHm(endTime, 23, 59);
      endDt = DateTime(date.year, date.month, date.day, eH, eM);
    }

    if (!refNow.isBefore(endDt)) return TempUseStatus.completed;
    if (!refNow.isBefore(startDt)) return TempUseStatus.inProgress;
    return TempUseStatus.upcoming;
  }

  TempUseStatus get effectiveStatus => effectiveStatusAt();
  String get statusLabel => effectiveStatus.label;
  bool get isEffectiveCompleted => effectiveStatus == TempUseStatus.completed;

  TempUseItem copyWith({
    DateTime? date,
    String? dateLabel,
    String? fullDateLabel,
    String? purpose,
    String? detailPurpose,
    String? requester,
    String? createdAt,
    String? createdById,
    String? startTime,
    String? endTime,
    bool? isCompleted,
  }) {
    return TempUseItem(
      id: id,
      date: date ?? this.date,
      dateLabel: dateLabel ?? this.dateLabel,
      fullDateLabel: fullDateLabel ?? this.fullDateLabel,
      purpose: purpose ?? this.purpose,
      detailPurpose: detailPurpose ?? this.detailPurpose,
      requester: requester ?? this.requester,
      createdAt: createdAt ?? this.createdAt,
      createdById: createdById ?? this.createdById,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }

  String? get timeRangeLabel {
    final st = startTime ?? '00:00';
    final et = endTime ?? '23:30';
    final dur = durationLabel;
    return dur != null ? '$st ~ $et ($dur)' : '$st ~ $et';
  }

  String? get durationLabel {
    final st = startTime ?? '00:00';
    final et = endTime ?? '23:30';
    final sParts = st.split(':');
    final eParts = et.split(':');
    if (sParts.length < 2 || eParts.length < 2) return null;
    final sH = int.tryParse(sParts[0]);
    final sM = int.tryParse(sParts[1]);
    final eH = int.tryParse(eParts[0]);
    final eM = int.tryParse(eParts[1]);
    if (sH == null || sM == null || eH == null || eM == null) return null;
    final diff = (eH * 60 + eM) - (sH * 60 + sM);
    if (diff <= 0) return null;
    final formatted = formatDurationKo(Duration(minutes: diff));
    return formatted.isEmpty ? null : formatted;
  }

  String get displayDateLabel {
    const weekdays = ['월', '화', '수', '목', '금', '토', '일'];
    final wd = weekdays[date.weekday - 1];
    return '${date.month}월 ${date.day}일 ($wd) · ${timeRangeLabel!}';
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
      createdById: (json['created_by_id'] ?? json['createdById'])?.toString(),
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

enum NoticeCategory {
  reservation('RESERVATION', '예약 안내'),
  rules('RULES', '이용 수칙'),
  facility('FACILITY', '시설/장비'),
  general('GENERAL', '일반 공지');

  const NoticeCategory(this.code, this.label);
  final String code;
  final String label;

  static NoticeCategory fromCode(String? raw) {
    final upper = (raw ?? '').trim().toUpperCase();
    for (final cat in NoticeCategory.values) {
      if (cat.code == upper) return cat;
    }
    return NoticeCategory.general;
  }
}

class NoticeItem {
  const NoticeItem({
    required this.id,
    required this.title,
    required this.content,
    required this.category,
    this.categoryLabel,
    this.isPinned = false,
    this.photoAssets = const [],
    this.authorId,
    required this.authorName,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final String content;
  final NoticeCategory category;
  final String? categoryLabel;
  final bool isPinned;
  final List<String> photoAssets;
  final String? authorId;
  final String authorName;
  final DateTime createdAt;
  final DateTime updatedAt;

  String get displayCategoryLabel =>
      (categoryLabel != null && categoryLabel!.trim().isNotEmpty)
          ? categoryLabel!
          : category.label;

  bool get isEdited =>
      updatedAt.difference(createdAt).inSeconds.abs() >= 60;

  static String _formatKstDateTime(DateTime dt) {
    final local = dt.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${local.year}.${two(local.month)}.${two(local.day)} '
        '${two(local.hour)}:${two(local.minute)}';
  }

  String get formattedCreatedAt => _formatKstDateTime(createdAt);
  String get formattedUpdatedAt => _formatKstDateTime(updatedAt);

  NoticeItem copyWith({
    String? id,
    String? title,
    String? content,
    NoticeCategory? category,
    String? categoryLabel,
    bool? isPinned,
    List<String>? photoAssets,
    String? authorId,
    String? authorName,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    final nextCategory = category ?? this.category;
    return NoticeItem(
      id: id ?? this.id,
      title: title ?? this.title,
      content: content ?? this.content,
      category: nextCategory,
      categoryLabel: categoryLabel ?? nextCategory.label,
      isPinned: isPinned ?? this.isPinned,
      photoAssets: photoAssets ?? this.photoAssets,
      authorId: authorId ?? this.authorId,
      authorName: authorName ?? this.authorName,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory NoticeItem.fromJson(Map<String, dynamic> json) {
    final category = NoticeCategory.fromCode(json['category']?.toString());
    final created =
        DateTime.tryParse(json['created_at']?.toString() ?? '')?.toLocal() ??
            DateTime.now();
    final updated =
        DateTime.tryParse(json['updated_at']?.toString() ?? '')?.toLocal() ??
            created;
    return NoticeItem(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      content: (json['content'] ?? '').toString(),
      category: category,
      categoryLabel: json['category_label']?.toString(),
      isPinned: json['is_pinned'] == true,
      photoAssets: (json['photo_assets'] as List<dynamic>? ?? const [])
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList(),
      authorId: json['author_id']?.toString(),
      authorName: (json['author_name']?.toString().trim().isNotEmpty == true)
          ? json['author_name'].toString().trim()
          : '운영자',
      createdAt: created,
      updatedAt: updated,
    );
  }
}
