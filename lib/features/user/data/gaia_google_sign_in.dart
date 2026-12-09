import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'user_api.dart';

class GaiaGoogleSignIn {
  static const iosClientId = String.fromEnvironment(
    'GAIA_GOOGLE_IOS_CLIENT_ID',
  );
  static Future<void>? _initialized;

  static bool get supported =>
      kIsWeb ||
      defaultTargetPlatform == TargetPlatform.android ||
      (defaultTargetPlatform == TargetPlatform.iOS && iosClientId.isNotEmpty);

  static Future<GoogleSignIn> initialize(UserApi api) async {
    final signIn = GoogleSignIn.instance;
    try {
      await (_initialized ??= _initialize(signIn, api));
    } catch (_) {
      _initialized = null;
      rethrow;
    }
    return signIn;
  }

  static Future<String?> idToken(UserApi api) async {
    final signIn = await initialize(api);
    try {
      final account = await signIn.authenticate();
      return account.authentication.idToken ??
          (throw const UserApiException('Google tidak mengirim ID token.'));
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) return null;
      if (error.code == GoogleSignInExceptionCode.clientConfigurationError) {
        throw const UserApiException(
          'Konfigurasi login Google pada aplikasi ini belum lengkap.',
        );
      }
      throw const UserApiException('Login Google gagal. Coba lagi.');
    }
  }

  static Future<void> _initialize(GoogleSignIn signIn, UserApi api) async {
    final config = await api.request('GET', 'google/');
    final clientId = config['client_id'];
    if (clientId is! String || clientId.isEmpty) {
      throw const UserApiException('Konfigurasi Google Gaia belum tersedia.');
    }
    await signIn.initialize(
      serverClientId: kIsWeb ? null : clientId,
      clientId: kIsWeb
          ? clientId
          : defaultTargetPlatform == TargetPlatform.iOS
          ? iosClientId
          : null,
    );
  }
}
