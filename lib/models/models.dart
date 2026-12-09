import 'package:flutter/material.dart';

enum UserRole {
  admin('운영자'),
  membership('멤버십'),
  general('일반');

  const UserRole(this.label);
  final String label;
}

class Participant {
  const Participant({
    required this.id,
    required this.name,
    this.isGuest = false,
    this.invitedBy,
  });

  final String id;
  final String name;
  final bool isGuest;
  final String? invitedBy;
}

class Reservation {
  const Reservation({
    required this.id,
    required this.dateLabel,
    required this.title,
    required this.description,
    required this.hostName,
    this.maxParticipants = 12,
    this.status = '모집 중',
    required this.accentColor,
    required this.icon,
    required this.participants,
    required this.inviteToken,
  });

  final String id;
  final String dateLabel;
  final String title;
  final String description;
  final String hostName;
  final int maxParticipants;
  final String status;
  final Color accentColor;
  final IconData icon;
  final List<Participant> participants;
  final String inviteToken;

  Reservation copyWith({
    String? id,
    String? dateLabel,
    String? title,
    String? description,
    String? hostName,
    int? maxParticipants,
    String? status,
    Color? accentColor,
    IconData? icon,
    List<Participant>? participants,
    String? inviteToken,
  }) {
    return Reservation(
      id: id ?? this.id,
      dateLabel: dateLabel ?? this.dateLabel,
      title: title ?? this.title,
      description: description ?? this.description,
      hostName: hostName ?? this.hostName,
      maxParticipants: maxParticipants ?? this.maxParticipants,
      status: status ?? this.status,
      accentColor: accentColor ?? this.accentColor,
      icon: icon ?? this.icon,
      participants: participants ?? this.participants,
      inviteToken: inviteToken ?? this.inviteToken,
    );
  }
}

class GoodsItem {
  const GoodsItem({
    required this.id,
    required this.name,
    required this.giver,
    required this.receiver,
    required this.dateLabel,
    required this.memo,
    this.isReceived = false,
    this.verifiedAt,
  });

  final String id;
  final String name;
  final String giver;
  final String receiver;
  final String dateLabel;
  final String memo;
  final bool isReceived;
  final String? verifiedAt;

  GoodsItem copyWith({
    bool? isReceived,
    String? verifiedAt,
  }) {
    return GoodsItem(
      id: id,
      name: name,
      giver: giver,
      receiver: receiver,
      dateLabel: dateLabel,
      memo: memo,
      isReceived: isReceived ?? this.isReceived,
      verifiedAt: verifiedAt ?? this.verifiedAt,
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
}
