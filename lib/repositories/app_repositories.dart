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
    );
    final data = res.data;
    if (data == null) return null;
    if (data['access'] is String) {
      _client.setAccessToken(data['access'] as String);
    }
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
    );
    final data = res.data;
    if (data == null) return null;
    return AppUser.fromJson(data);
  }

  void logout() {
    _client.setAccessToken(null);
  }
}

class ReservationRepository {
  ReservationRepository(this._client);

  final ApiClient _client;

  Future<List<Reservation>?> fetchMonthly(int year, int month) async {
    if (!ApiConfig.enableRemoteApi) return null;
    final res = await _client.get<List<dynamic>>(
      '/reservations/',
      queryParameters: {'year': year, 'month': month},
    );
    return res.data
        ?.whereType<Map<String, dynamic>>()
        .map(Reservation.fromJson)
        .toList();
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
}

class AdminRepository {
  AdminRepository(this._client);

  final ApiClient _client;

  Future<List<MemberRecord>?> fetchMembers() async {
    if (!ApiConfig.enableRemoteApi) return null;
    final res = await _client.get<List<dynamic>>('/admin/users/');
    return res.data
        ?.whereType<Map<String, dynamic>>()
        .map(MemberRecord.fromJson)
        .toList();
  }
}
