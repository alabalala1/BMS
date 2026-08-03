// Typed errors for the Google Drive backup feature. Keeping them in one
// place lets the provider/UI translate each failure into a clear Arabic
// message without inspecting raw exception text.

/// Why an authentication step failed.
enum AuthReason {
  /// User pressed back on the account picker.
  cancelled,

  /// User denied a permission/scope or revoked access.
  denied,

  /// Access token expired and couldn't be refreshed.
  expired,

  /// Tried to do something while not signed in.
  notSignedIn,

  /// Anything else (network glitch during auth, platform error, ...).
  failed,
}

class DriveAuthException implements Exception {
  final AuthReason reason;
  final String message;
  const DriveAuthException({required this.reason, required this.message});

  @override
  String toString() => 'DriveAuthException($reason): $message';
}

/// No internet connection (socket failure / DNS / connection refused).
class NoInternetException implements Exception {
  final String message;
  const NoInternetException([this.message = 'لا يوجد اتصال بالإنترنت']);

  @override
  String toString() => message;
}

/// A non-auth error returned by the Google Drive REST API
/// (e.g. rate limit, quota, file not found).
class DriveApiException implements Exception {
  final int statusCode;
  final String message;
  const DriveApiException(this.statusCode, this.message);

  @override
  String toString() => 'DriveApiException($statusCode): $message';
}
