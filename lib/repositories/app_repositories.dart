import 'dart:typed_data';

import '../core/api_client.dart';
import '../models/models.dart';

class AuthRepository {
  AuthRepository(this._client);

  final ApiClient _client;

  Future<AppUser?> login({
    required String email,
    required String password,
  }) async {
    if (!ApiConfig.enableRemoteApi) return null;
    final res = await _client.post<Map<String, dynamic>>(
      '/auth/login/',
      data: {'email': email, 'password': password},
      skipAuth: true,
    );
    final data = res.data;
    if (data == null) return null;
    _client.setTokens(
      accessToken: data['access']?.toString(),
      refreshToken: data['refresh']?.toString(),
    );
    if (data['user'] is Map<String, dynamic>) {
      return AppUser.fromJson(data['user'] as Map<String, dynamic>);
    }
    return null;
  }

  Future<AppUser?> signup({
    required String name,
    required String email,
    required String password,
  }) async {
    if (!ApiConfig.enableRemoteApi) return null;
    final res = await _client.post<Map<String, dynamic>>(
      '/auth/signup/',
      data: {'nickname': name, 'email': email, 'password': password},
      skipAuth: true,
    );
    final data = res.data;
    if (data == null) return null;
    _client.setTokens(
      accessToken: data['access']?.toString(),
      refreshToken: data['refresh']?.toString(),
    );
    if (data['user'] is Map<String, dynamic>) {
      return AppUser.fromJson(data['user'] as Map<String, dynamic>);
    }
    return AppUser.fromJson(data);
  }

  Future<AppUser?> fetchMe() async {
    if (!ApiConfig.enableRemoteApi) return null;
    final res = await _client.get<Map<String, dynamic>>('/auth/me/');
    final data = res.data;
    if (data == null) return null;
    return AppUser.fromJson(data);
  }

  Future<bool> refresh() async {
    if (!ApiConfig.enableRemoteApi) return false;
    final refreshToken = _client.refreshToken;
    if (refreshToken == null || refreshToken.isEmpty) return false;
    final res = await _client.post<Map<String, dynamic>>(
      '/auth/refresh/',
      data: {'refresh': refreshToken},
      skipAuth: true,
    );
    final data = res.data;
    final newAccess = data?['access']?.toString();
    if (newAccess == null || newAccess.isEmpty) return false;
    _client.setTokens(
      accessToken: newAccess,
      refreshToken: data?['refresh']?.toString(),
    );
    return true;
  }

  void logout() {
    _client.clearTokens();
  }

  Future<List<MentionUser>?> searchMentions({String? query}) async {
    if (!ApiConfig.enableRemoteApi) return null;
    final clean = query?.trim().replaceFirst(RegExp(r'^@+'), '').trim();
    final res = await _client.get<List<dynamic>>(
      '/users/mentions/',
      queryParameters:
          (clean != null && clean.isNotEmpty) ? {'q': clean} : null,
    );
    return res.data
        ?.whereType<Map<String, dynamic>>()
        .map(MentionUser.fromJson)
        .toList();
  }
}

class ReservationRepository {
  ReservationRepository(this._client);

  final ApiClient _client;

  Future<List<Reservation>?> fetchReservations({int? year, int? month}) async {
    if (!ApiConfig.enableRemoteApi) return null;
    final query = <String, dynamic>{};
    if (year != null) query['year'] = year;
    if (month != null) query['month'] = month;
    final res = await _client.get<List<dynamic>>(
      '/reservations/',
      queryParameters: query.isEmpty ? null : query,
    );
    return res.data
        ?.whereType<Map<String, dynamic>>()
        .map(Reservation.fromJson)
        .toList();
  }

  Future<List<Reservation>?> fetchMonthly(int year, int month) {
    return fetchReservations(year: year, month: month);
  }

  Future<Reservation?> fetchDetail(String id) async {
    if (!ApiConfig.enableRemoteApi) return null;
    final res = await _client.get<Map<String, dynamic>>('/reservations/$id/');
    final data = res.data;
    if (data == null) return null;
    return Reservation.fromJson(data);
  }

  Future<Reservation?> create({
    required String title,
    required String description,
    required String notice,
    required DateTime startAt,
    required DateTime endAt,
    int maxParticipants = 10,
    String? imageAsset,
  }) async {
    if (!ApiConfig.enableRemoteApi) return null;
    final res = await _client.post<Map<String, dynamic>>(
      '/reservations/',
      data: {
        'title': title,
        'description': description,
        'notice': notice,
        'start_at': startAt.toUtc().toIso8601String(),
        'end_at': endAt.toUtc().toIso8601String(),
        'max_participants': maxParticipants,
        'image_asset': ?imageAsset,
      },
    );
    final data = res.data;
    if (data == null) return null;
    return Reservation.fromJson(data);
  }

  Future<Reservation?> update(
    String id, {
    String? title,
    String? description,
    String? notice,
    DateTime? startAt,
    DateTime? endAt,
    int? maxParticipants,
    String? imageAsset,
    bool? isRecruitmentClosed,
  }) async {
    if (!ApiConfig.enableRemoteApi) return null;
    final res = await _client.patch<Map<String, dynamic>>(
      '/reservations/$id/',
      data: {
        'title': ?title,
        'description': ?description,
        'notice': ?notice,
        if (startAt != null) 'start_at': startAt.toUtc().toIso8601String(),
        if (endAt != null) 'end_at': endAt.toUtc().toIso8601String(),
        'max_participants': ?maxParticipants,
        'image_asset': ?imageAsset,
        'is_recruitment_closed': ?isRecruitmentClosed,
      },
    );
    final data = res.data;
    if (data == null) return null;
    return Reservation.fromJson(data);
  }

  Future<void> delete(String id) async {
    if (!ApiConfig.enableRemoteApi) return;
    await _client.delete<void>('/reservations/$id/');
  }

  Future<Reservation?> join(String id) async {
    if (!ApiConfig.enableRemoteApi) return null;
    final res = await _client.post<Map<String, dynamic>>(
      '/reservations/$id/join/',
    );
    final data = res.data;
    if (data == null) return null;
    return Reservation.fromJson(data);
  }

  Future<Reservation?> leave(String id) async {
    if (!ApiConfig.enableRemoteApi) return null;
    final res = await _client.delete<Map<String, dynamic>>(
      '/reservations/$id/leave/',
    );
    final data = res.data;
    if (data == null) return null;
    return Reservation.fromJson(data);
  }

  Future<InviteLink?> createInvite(
    String reservationId, {
    String expiresIn = '7d',
  }) async {
    if (!ApiConfig.enableRemoteApi) return null;
    final res = await _client.post<Map<String, dynamic>>(
      '/reservations/$reservationId/invites/',
      data: {'expires_in': expiresIn},
    );
    final token = res.data?['token']?.toString();
    if (token == null || token.isEmpty) return null;
    return InviteLink(
      token: token,
      expiresAt: DateTime.tryParse(res.data?['expires_at']?.toString() ?? '')
          ?.toLocal(),
    );
  }

  Future<List<Participant>?> cancelGuest({
    required String token,
    required String nickname,
    required String pin,
  }) async {
    if (!ApiConfig.enableRemoteApi) return null;
    final res = await _client.post<Map<String, dynamic>>(
      '/invites/$token/cancel/',
      data: {'nickname': nickname, 'pin': pin},
      skipAuth: true,
    );
    final list = res.data?['participants'];
    if (list is! List) return const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(Participant.fromJson)
        .toList();
  }

  Future<Reservation?> removeParticipant(
    String reservationId,
    String participantId,
  ) async {
    if (!ApiConfig.enableRemoteApi) return null;
    final res = await _client.delete<Map<String, dynamic>>(
      '/reservations/$reservationId/participants/$participantId/',
    );
    final data = res.data;
    if (data == null) return null;
    return Reservation.fromJson(data);
  }

  Future<InviteDetails?> fetchInviteByToken(String token) async {
    if (!ApiConfig.enableRemoteApi) return null;
    final res = await _client.get<Map<String, dynamic>>(
      '/invites/$token/',
      skipAuth: true,
    );
    final data = res.data;
    if (data == null) return null;
    return InviteDetails.fromJson(data);
  }

  Future<InviteDetails?> joinAsGuest({
    required String token,
    required String nickname,
    required String pin,
  }) async {
    if (!ApiConfig.enableRemoteApi) return null;
    final res = await _client.post<Map<String, dynamic>>(
      '/invites/$token/join/',
      data: {'nickname': nickname, 'pin': pin},
      skipAuth: true,
    );
    final data = res.data;
    if (data == null) return null;
    return InviteDetails.fromJson(data);
  }
}

class GoodsRepository {
  GoodsRepository(this._client);

  final ApiClient _client;

  Future<List<GoodsItem>?> fetchAll() async {
    if (!ApiConfig.enableRemoteApi) return null;
    final res = await _client.get<List<dynamic>>('/goods/');
    return res.data
        ?.whereType<Map<String, dynamic>>()
        .map(GoodsItem.fromJson)
        .toList();
  }

  Future<GoodsItem?> create({
    required String name,
    required String meetingTag,
    required String giver,
    required String givenDate,
    required String receiver,
    String? receiverUserId,
    List<String>? receiverUserIds,
    required String description,
    List<String>? photoAssets,
  }) async {
    if (!ApiConfig.enableRemoteApi) return null;
    final parsedReceiverId =
        receiverUserId != null ? int.tryParse(receiverUserId) : null;
    final parsedIds = (receiverUserIds ?? const <String>[])
        .map(int.tryParse)
        .whereType<int>()
        .toList();
    final res = await _client.post<Map<String, dynamic>>(
      '/goods/',
      data: {
        'name': name,
        'meeting_tag': meetingTag,
        'giver': giver,
        'given_date': givenDate,
        'receiver': receiver,
        if (parsedIds.isNotEmpty)
          'receiver_user_ids': parsedIds
        else if (parsedReceiverId != null)
          'receiver_user_ids': [parsedReceiverId],
        'description': description,
        'photo_assets': ?photoAssets,
      },
    );
    final data = res.data;
    if (data == null) return null;
    return GoodsItem.fromJson(data);
  }

  Future<GoodsItem?> update(
    String id, {
    required String name,
    required String description,
    required List<String> receiverUserIds,
    required List<String> photoAssets,
  }) async {
    if (!ApiConfig.enableRemoteApi) return null;
    final res = await _client.patch<Map<String, dynamic>>(
      '/goods/$id/',
      data: {
        'name': name,
        'description': description,
        'receiver_user_ids':
            receiverUserIds.map(int.tryParse).whereType<int>().toList(),
        'photo_assets': photoAssets,
      },
    );
    final data = res.data;
    if (data == null) return null;
    return GoodsItem.fromJson(data);
  }

  Future<void> delete(String id) async {
    if (!ApiConfig.enableRemoteApi) return;
    await _client.delete<dynamic>('/goods/$id/');
  }

  Future<GoodsItem?> verifyReceipt(
    String id, {
    String? verificationPhotoAsset,
  }) async {
    if (!ApiConfig.enableRemoteApi) return null;
    final res = await _client.patch<Map<String, dynamic>>(
      '/goods/$id/verify/',
      data: {
        'verification_photo_asset': ?verificationPhotoAsset,
      },
    );
    final data = res.data;
    if (data == null) return null;
    return GoodsItem.fromJson(data);
  }
}

class TempUseRepository {
  TempUseRepository(this._client);

  final ApiClient _client;

  Future<List<TempUseItem>?> fetchAll() async {
    if (!ApiConfig.enableRemoteApi) return null;
    final res = await _client.get<List<dynamic>>('/temp-uses/');
    return res.data
        ?.whereType<Map<String, dynamic>>()
        .map(TempUseItem.fromJson)
        .toList();
  }

  Future<TempUseItem?> create({
    required DateTime date,
    required String detailPurpose,
    required String requester,
    String? startTime,
    String? endTime,
  }) async {
    if (!ApiConfig.enableRemoteApi) return null;
    final isoDate =
        '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    final res = await _client.post<Map<String, dynamic>>(
      '/temp-uses/',
      data: {
        'use_date': isoDate,
        'detail_purpose': detailPurpose,
        'user_name': requester,
        if (startTime != null && startTime.isNotEmpty) 'start_time': startTime,
        if (endTime != null && endTime.isNotEmpty) 'end_time': endTime,
      },
    );
    final data = res.data;
    if (data == null) return null;
    return TempUseItem.fromJson(data);
  }

  Future<TempUseItem?> complete(String id) async {
    if (!ApiConfig.enableRemoteApi) return null;
    final res = await _client.patch<Map<String, dynamic>>(
      '/temp-uses/$id/complete/',
    );
    final data = res.data;
    if (data == null) return null;
    return TempUseItem.fromJson(data);
  }

  Future<TempUseItem> update({
    required String id,
    required DateTime date,
    required String detailPurpose,
    required String startTime,
    required String endTime,
  }) async {
    if (!ApiConfig.enableRemoteApi) {
      throw ApiException(message: '원격 API가 비활성화되어 있습니다.');
    }
    final isoDate =
        '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    final res = await _client.patch<Map<String, dynamic>>(
      '/temp-uses/$id/',
      data: {
        'use_date': isoDate,
        'detail_purpose': detailPurpose,
        'start_time': startTime,
        'end_time': endTime,
      },
    );
    final data = res.data;
    if (data == null) {
      throw ApiException(message: '임시 사용 수정 응답이 비어 있습니다.');
    }
    return TempUseItem.fromJson(data);
  }

  Future<void> delete(String id) async {
    if (!ApiConfig.enableRemoteApi) return;
    await _client.delete<dynamic>('/temp-uses/$id/');
  }
}

class AdminRepository {
  AdminRepository(this._client);

  final ApiClient _client;

  Future<List<MemberRecord>?> fetchMembers({String? search}) async {
    if (!ApiConfig.enableRemoteApi) return null;
    final res = await _client.get<List<dynamic>>(
      '/admin/users/',
      queryParameters: (search != null && search.isNotEmpty)
          ? {'search': search}
          : null,
    );
    return res.data
        ?.whereType<Map<String, dynamic>>()
        .map(MemberRecord.fromJson)
        .toList();
  }

  Future<MemberRecord?> updateMemberRole(String id, UserRole role) async {
    if (!ApiConfig.enableRemoteApi) return null;
    final roleStr = switch (role) {
      UserRole.admin => 'ADMIN',
      UserRole.membership => 'MEMBERSHIP',
      UserRole.general => 'GENERAL',
    };
    final res = await _client.patch<Map<String, dynamic>>(
      '/admin/users/$id/role/',
      data: {'role': roleStr},
    );
    final data = res.data;
    if (data == null) return null;
    return MemberRecord.fromJson(data);
  }
}

class UploadRepository {
  UploadRepository(this._client);

  final ApiClient _client;

  Future<String?> uploadImage({
    required Uint8List bytes,
    required String filename,
  }) async {
    if (!ApiConfig.enableRemoteApi) return null;
    final res = await _client.postMultipart<Map<String, dynamic>>(
      '/uploads/image/',
      bytes: bytes,
      filename: filename,
    );
    return res.data?['url']?.toString();
  }
}

class NoticeRepository {
  NoticeRepository(this._client);

  final ApiClient _client;

  Future<List<NoticeItem>?> fetchAll({
    String? category,
    bool? pinned,
    String? query,
    String sort = 'latest',
  }) async {
    if (!ApiConfig.enableRemoteApi) return null;
    final params = <String, dynamic>{'sort': sort};
    if (category != null && category.trim().isNotEmpty) {
      params['category'] = category.trim();
    }
    if (pinned != null) {
      params['pinned'] = pinned ? 'true' : 'false';
    }
    if (query != null && query.trim().isNotEmpty) {
      params['q'] = query.trim();
    }
    final res = await _client.get<List<dynamic>>(
      '/notices/',
      queryParameters: params,
      skipAuth: true,
    );
    return res.data
        ?.whereType<Map<String, dynamic>>()
        .map(NoticeItem.fromJson)
        .toList();
  }

  Future<NoticeItem?> fetchDetail(String id) async {
    if (!ApiConfig.enableRemoteApi) return null;
    final res = await _client.get<Map<String, dynamic>>(
      '/notices/$id/',
      skipAuth: true,
    );
    final data = res.data;
    if (data == null) return null;
    return NoticeItem.fromJson(data);
  }

  Future<NoticeItem?> create({
    required String title,
    required String content,
    required NoticeCategory category,
    required bool isPinned,
    List<String> photoAssets = const [],
  }) async {
    if (!ApiConfig.enableRemoteApi) return null;
    final res = await _client.post<Map<String, dynamic>>(
      '/notices/',
      data: {
        'title': title,
        'content': content,
        'category': category.code,
        'is_pinned': isPinned,
        'photo_assets': photoAssets,
      },
    );
    final data = res.data;
    if (data == null) return null;
    return NoticeItem.fromJson(data);
  }

  Future<NoticeItem?> update(
    String id, {
    String? title,
    String? content,
    NoticeCategory? category,
    bool? isPinned,
    List<String>? photoAssets,
  }) async {
    if (!ApiConfig.enableRemoteApi) return null;
    final res = await _client.patch<Map<String, dynamic>>(
      '/notices/$id/',
      data: {
        'title': ?title,
        'content': ?content,
        if (category != null) 'category': category.code,
        'is_pinned': ?isPinned,
        'photo_assets': ?photoAssets,
      },
    );
    final data = res.data;
    if (data == null) return null;
    return NoticeItem.fromJson(data);
  }

  Future<void> delete(String id) async {
    if (!ApiConfig.enableRemoteApi) return;
    await _client.delete<void>('/notices/$id/');
  }
}
