import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';
import 'google_drive_exceptions.dart';

/// Handles Google authentication, fully separated from the UI.
///
/// Uses the `drive.file` scope: the app can only see/create files it made
/// (the "MyApp Backups" folder and its contents) — never the user's whole
/// Drive. Each end user signs in with their own account, so backups are
/// isolated per user.
class GoogleSignInService {
  // --- CONFIG ----------------------------------------------------------------
  // This Client ID comes from the Google Cloud Console (Android OAuth client).
  // See SETUP_GOOGLE_DRIVE.md. For Android-only flows the package name +
  // signing SHA-1 registered in the console are what authorize the app —
  // the Client ID itself is matched server-side and is not a secret.
  //
  // Leave as null to use google_sign_in's default (no serverClientId), which
  // is fine for an Android-only app. Set it only if you also need a server
  // backend.
  static const String? _serverClientId = null;

  static const List<String> _scopes = [drive.DriveApi.driveFileScope];

  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: _scopes,
    serverClientId: _serverClientId,
  );

  GoogleSignInAccount? _currentUser;

  GoogleSignInAccount? get currentUser => _currentUser;

  bool get isSignedIn => _currentUser != null;

  /// Returns the currently signed-in account, restoring a previous session
  /// if possible. Does NOT show any UI — safe to call on app start.
  Future<GoogleSignInAccount?> tryRestoreSession() async {
    try {
      _currentUser = await _googleSignIn.signInSilently();
      return _currentUser;
    } on PlatformException catch (e) {
      // signInSilently throws when there's no previous session or the user
      // has revoked access — both are normal and not errors from the user's
      // perspective.
      debugPrint('signInSilently: ${e.code} ${e.message}');
      _currentUser = null;
      return null;
    }
  }

  /// Shows the native Google account picker. Throws a [DriveAuthException]
  /// if the user cancels, denies permission, or auth otherwise fails.
  Future<GoogleSignInAccount> signIn() async {
    try {
      final account = await _googleSignIn.signIn();

      if (account == null) {
        // User pressed back on the account picker.
        throw const DriveAuthException(
          reason: AuthReason.cancelled,
          message: 'تم إلغاء تسجيل الدخول',
        );
      }

      _currentUser = account;
      return account;
    } on DriveAuthException {
      rethrow;
    } on PlatformException catch (e) {
      final code = e.code;
      if (code.contains('sign_in_canceled') || code.contains('canceled')) {
        throw const DriveAuthException(
          reason: AuthReason.cancelled,
          message: 'تم إلغاء تسجيل الدخول',
        );
      }
      debugPrint('GoogleSignIn PlatformException: ${e.code} ${e.message}');
      throw DriveAuthException(
        reason: AuthReason.denied,
        message: 'تعذّر تسجيل الدخول: ${e.message ?? e.code}',
      );
    } catch (e) {
      debugPrint('GoogleSignIn error: $e');
      throw DriveAuthException(
        reason: AuthReason.failed,
        message: 'حدث خطأ غير متوقع أثناء تسجيل الدخول',
      );
    }
  }

  Future<void> signOut() async {
    await _googleSignIn.signOut();
    _currentUser = null;
  }

  /// Returns an authenticated [http.Client] backed by the signed-in user's
  /// OAuth tokens. `google_sign_in` refreshes the access token automatically
  /// when it expires, so each request goes out with a fresh token.
  ///
  /// Throws [DriveAuthException] if not signed in or the auth headers can't
  /// be obtained (e.g. user revoked permission).
  Future<http.Client> getAuthClient() async {
    final account = _currentUser ?? await tryRestoreSession();
    if (account == null) {
      throw const DriveAuthException(
        reason: AuthReason.notSignedIn,
        message: 'يجب تسجيل الدخول أولاً',
      );
    }

    final GoogleSignInAuthentication auth;
    try {
      auth = await account.authentication;
    } catch (e) {
      debugPrint('authentication error: $e');
      throw const DriveAuthException(
        reason: AuthReason.expired,
        message: 'انتهت صلاحية الجلسة، يرجى تسجيل الدخول مجدداً',
      );
    }

    final token = auth.accessToken;
    if (token == null) {
      throw const DriveAuthException(
        reason: AuthReason.expired,
        message: 'انتهت صلاحية الجلسة، يرجى تسجيل الدخول مجدداً',
      );
    }

    return _GoogleAuthHttpClient(token, this);
  }
}

/// An [http.Client] that injects the Google OAuth bearer token into every
/// request. On a 401 it asks [GoogleSignInService] to refresh the account's
/// auth (which `google_sign_in` does transparently) and retries once.
class _GoogleAuthHttpClient extends http.BaseClient {
  String _accessToken;
  final GoogleSignInService _auth;
  final http.Client _inner = IOClient(HttpClient()..userAgent = null);

  _GoogleAuthHttpClient(this._accessToken, this._auth);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final response = await _withAuth(request);
    if (response.statusCode == 401) {
      // Token may have expired — refresh and retry once.
      final refreshed = await _refreshToken();
      if (refreshed) {
        return _withAuth(request);
      }
    }
    return response;
  }

  Future<http.StreamedResponse> _withAuth(http.BaseRequest request) async {
    request.headers['Authorization'] = 'Bearer $_accessToken';
    return _inner.send(request);
  }

  Future<bool> _refreshToken() async {
    try {
      final account = _auth.currentUser;
      if (account == null) return false;
      final newAuth = await account.authentication;
      if (newAuth.accessToken != null) {
        _accessToken = newAuth.accessToken!;
        return true;
      }
    } catch (e) {
      debugPrint('token refresh failed: $e');
    }
    return false;
  }

  @override
  void close() => _inner.close();
}
