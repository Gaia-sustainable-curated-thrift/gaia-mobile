import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../domain/entities/user_profile.dart';
import 'user_api.dart';

class UserSession extends ChangeNotifier {
  UserSession({UserApi? api, this._storage}) : api = api ?? UserApi() {
    this.api.onUnauthorized = clear;
  }

  final UserApi api;
  final FlutterSecureStorage? _storage;
  UserProfile? user;
  bool restoring = false;
  bool restoreFailed = false;
  int _generation = 0;
  Future<void>? _restoration;
  Future<void> _storageWrites = Future.value();

  Future<void> restore() {
    final pending = _restoration;
    if (pending != null) return pending;
    final storage = _storage;
    if (storage == null || user != null) return Future.value();
    return _restoration = _restore(storage)
        .whenComplete(() => _restoration = null);
  }

  Future<void> _restore(FlutterSecureStorage storage) async {
    final generation = ++_generation;
    restoring = true;
    restoreFailed = false;
    notifyListeners();
    try {
      await _storageWrites;
      final token = await storage
          .read(key: api.sessionStorageKey)
          .timeout(const Duration(seconds: 3));
      if (generation != _generation || token == null || token.isEmpty) return;
      final response = await api
          .restoreProfile(token)
          .timeout(const Duration(seconds: 6));
      if (generation == _generation) {
        api.token = token;
        user = UserProfile(response);
      }
    } on UserApiException catch (error) {
      if (generation != _generation) return;
      if (error.statusCode == 401) {
        clear();
      } else {
        restoreFailed = true;
      }
    } catch (_) {
      if (generation != _generation) return;
      restoreFailed = true;
    } finally {
      if (generation == _generation) {
        restoring = false;
        notifyListeners();
      }
    }
  }

  void _storeToken(String? token) {
    final storage = _storage;
    if (storage == null) return;
    _storageWrites = _storageWrites.then((_) async {
      try {
        await storage
            .write(key: api.sessionStorageKey, value: token)
            .timeout(const Duration(seconds: 3));
      } catch (_) {
        // A storage failure never falls back to saving credentials unencrypted.
      }
    });
  }

  Future<String?> authenticate(
    String action,
    Map<String, dynamic> fields,
  ) async {
    final generation = ++_generation;
    final response = await api.request('POST', '$action/', fields);
    if (generation != _generation) return null;
    final token = response['token'];
    final profile = response['user'];
    if (token is! String || token.isEmpty || profile is! Map<String, dynamic>) {
      throw const UserApiException(
        'Respons login Gaia tidak lengkap. Coba lagi.',
      );
    }
    api.token = token;
    user = UserProfile(profile);
    restoring = false;
    restoreFailed = false;
    _storeToken(token);
    notifyListeners();
    await _storageWrites;
    final warning = response['warning'];
    return warning is String ? warning : null;
  }

  Future<void> refreshProfile() async {
    final generation = _generation;
    final response = await api.request('GET', 'me/');
    if (generation != _generation) return;
    user = UserProfile(response);
    notifyListeners();
  }

  Future<void> verifyEmail(String code) async {
    final generation = _generation;
    final response = await api.request('POST', 'verify/confirm/', {
      'code': code,
    });
    if (generation != _generation) return;
    user = UserProfile({...?user?.data, ...response});
    notifyListeners();
  }

  Future<void> saveProfile(
    Map<String, dynamic> fields, {
    http.MultipartFile? avatar,
  }) async {
    final generation = _generation;
    final response = avatar == null
        ? await api.request('PATCH', 'me/', fields)
        : await api.uploadProfile(fields, avatar);
    if (generation != _generation) return;
    user = UserProfile({...?user?.data, ...response});
    notifyListeners();
  }

  Future<void> logout() async {
    final generation = ++_generation;
    await api.request('POST', 'logout/');
    if (generation == _generation) clear();
    await _storageWrites;
  }

  void clear() {
    _generation++;
    api.token = null;
    user = null;
    restoring = false;
    restoreFailed = false;
    _storeToken(null);
    notifyListeners();
  }

  @override
  void dispose() {
    _generation++;
    api.onUnauthorized = null;
    api.close();
    super.dispose();
  }
}

class UserScope extends InheritedNotifier<UserSession> {
  const UserScope({
    super.key,
    required UserSession session,
    required super.child,
  }) : super(notifier: session);

  static UserSession of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<UserScope>()!.notifier!;

  static UserSession? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<UserScope>()?.notifier;
}
