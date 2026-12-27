import 'api_client.dart';
import 'token_store.dart';

class UserProfile {
  const UserProfile(this.id, this.email, this.nickname, this.level, this.timezone);
  final String id, email, nickname, level, timezone;

  factory UserProfile.fromJson(Object? value) {
    if (value is! Map<String, dynamic> ||
        ['id', 'email', 'nickname', 'level', 'timezone']
            .any((key) => value[key] is! String)) {
      throw const ApiException('invalid_profile');
    }
    return UserProfile(value['id'] as String, value['email'] as String,
        value['nickname'] as String, value['level'] as String,
        value['timezone'] as String);
  }
}

/// One instance per session. Serializes credential-changing operations.
class AuthService {
  AuthService(this.api, {this.store});
  final TokenStore? store;
  final ApiClient api;
  Future<void> _tail = Future<void>.value();
  Future<void>? _refreshing;

  Future<T> _serialize<T>(Future<T> Function() action) {
    final result = _tail.then((_) => action());
    _tail = result.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return result;
  }

  Future<void> _install(Object? value) async {
    if (value is! Map<String, dynamic> ||
        value['access_token'] is! String ||
        value['refresh_token'] is! String ||
        (value['access_token'] as String).isEmpty ||
        (value['refresh_token'] as String).isEmpty) {
      throw const ApiException('invalid_tokens');
    }
    await store?.write(value['refresh_token'] as String);
    api.tokens.accessToken = value['access_token'] as String;
    api.tokens.refreshToken = value['refresh_token'] as String;
  }

  Future<void> _clear() async {
    api.tokens.clear();
    await store?.clear();
  }

  Future<void> restore() => _serialize(() async {
    try {
      final token = await store?.read();
      if (token == null || token.isEmpty) return;
      api.tokens.refreshToken = token;
      await _rotate();
    } catch (_) {
      await _clear();
      rethrow;
    }
  });

  Future<void> register(String email, String password, String nickname) =>
      _serialize(() async {
        await api.request('POST', ['auth', 'register'], authenticated: false,
            body: {'email': email, 'password': password, 'nickname': nickname});
      });

  Future<void> login(String email, String password) => _serialize(() async {
    await _clear();
    await _install(await api.request('POST', ['auth', 'login'], authenticated: false,
        body: {'email': email, 'password': password}));
  });

  Future<void> refresh() {
    final existing = _refreshing;
    if (existing != null) return existing;
    final operation = _serialize(_rotate);
    final tracked = operation.whenComplete(() => _refreshing = null);
    _refreshing = tracked;
    return tracked;
  }

  Future<void> _rotate() async {
      final token = api.tokens.refreshToken;
      if (token == null || token.isEmpty) {
        throw const ApiException('authentication_required');
      }
      try {
        await _install(await api.request('POST', ['auth', 'refresh'],
            authenticated: false, body: {'refresh_token': token}));
      } catch (_) {
        // Rotation may have succeeded remotely even if the response was lost.
        // Never retry the old refresh token automatically.
        await _clear();
        rethrow;
      }
  }

  Future<void> logout() => _serialize(() async {
    final token = api.tokens.refreshToken;
    try {
      if (token != null && token.isNotEmpty) {
        await api.request('POST', ['auth', 'logout'], authenticated: false,
            body: {'refresh_token': token});
      }
    } finally {
      await _clear();
    }
  });

  /// Serialize the read and any rotation with login/logout so a retry
  /// cannot cross into another user's session. Only retry safe reads.
  Future<UserProfile> profile() => _serialize(() async {
    try {
      return UserProfile.fromJson(await api.request('GET', ['users', 'me']));
    } on ApiException catch (error) {
      if (error.status != 401 || api.tokens.refreshToken == null) rethrow;
      await _rotate();
      return UserProfile.fromJson(await api.request('GET', ['users', 'me']));
    }
  });

  Future<UserProfile> updateProfile({
    required String nickname,
    required String level,
    required String timezone,
  }) async => UserProfile.fromJson(await api.request(
      'PATCH', ['users', 'me'],
      body: {'nickname': nickname, 'level': level, 'timezone': timezone}));
}
