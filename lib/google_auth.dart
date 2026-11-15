// Google sign-in for the Drive backups (google_sign_in 7): the account, consent to the
// drive.file scope and the access tokens for the Drive API.

import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart';

import 'drive.dart';
import 'google_config.dart';

abstract class DriveAuth {
  /// Account picker and consent screen; returns the account email.
  /// Throws [DriveCancelled] when the person closes them, [DriveError] on other failures.
  Future<String> connect();

  /// Access token for drive.file of the account [email], or null when getting one needs the
  /// person. Always tries silently first; only with [interactive] may Google's consent screen
  /// then be shown.
  Future<String?> token({required String? email, bool interactive = false});

  /// Forgets a cached token that Drive refused, so the next [token] call gets a new one.
  Future<void> clearToken(String token);

  /// Signs out and revokes Nummi's access to Drive for the accounts used in this process.
  Future<void> disconnect();
}

class GoogleDriveAuth implements DriveAuth {
  static const scopes = ['https://www.googleapis.com/auth/drive.file'];
  Future<void>? _init;

  GoogleSignIn get _signIn => GoogleSignIn.instance;

  Future<void> _ready() => _init ??= _signIn.initialize(serverClientId: googleWebClientId);

  Future<T> _guard<T>(Future<T> Function() f) async {
    try {
      return await f();
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) throw DriveCancelled();
      throw DriveError(DriveErrorKind.other, e.description ?? e.code.name);
    } on PlatformException catch (e) {
      throw DriveError(DriveErrorKind.other, e.message ?? e.code);
    } on DriveError {
      rethrow;
    } on DriveCancelled {
      rethrow;
    } catch (e) {
      throw DriveError(DriveErrorKind.other, '${e.runtimeType}');
    }
  }

  @override
  Future<String> connect() => _guard(() async {
        await _ready();
        final a = await _signIn.authenticate(scopeHint: scopes);
        await a.authorizationClient.authorizeScopes(scopes);
        return a.email;
      });

  // Asking by email keeps the token tied to the connected account (no account chooser) and
  // lets the plugin revoke that account on disconnect.
  Future<String?> _tokenFor(String? email, {required bool prompt}) async {
    final t = await GoogleSignInPlatform.instance.clientAuthorizationTokensForScopes(ClientAuthorizationTokensForScopesParameters(
      request: AuthorizationRequestDetails(scopes: scopes, userId: null, email: email, promptIfUnauthorized: prompt),
    ));
    return t?.accessToken;
  }

  @override
  Future<String?> token({required String? email, bool interactive = false}) => _guard(() async {
        await _ready();
        final silent = await _tokenFor(email, prompt: false);
        if (silent != null || !interactive) return silent;
        return _tokenFor(email, prompt: true);
      });

  @override
  Future<void> clearToken(String token) => _guard(() async {
        await _ready();
        await _signIn.authorizationClient.clearAuthorizationToken(accessToken: token);
      });

  @override
  Future<void> disconnect() => _guard(() async {
        await _ready();
        await _signIn.disconnect();
      });
}
