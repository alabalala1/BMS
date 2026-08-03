import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/database/database_helper.dart';
import 'google_drive_exceptions.dart';
import 'google_drive_service.dart';
import 'google_sign_in_service.dart';

/// State + orchestration for the Google Drive backup feature.
///
/// All network/DB work happens here so the UI stays dumb. The UI only
/// reads state and calls these methods. Backup and restore are strictly
/// user-initiated — nothing here ever runs automatically.
class BackupProvider with ChangeNotifier {
  final GoogleSignInService _signIn = GoogleSignInService();
  late final GoogleDriveService _drive;

  // The last user-visible failure message (null = no error to show).
  String? _error;
  String? get error => _error;

  bool _isBusy = false;
  bool get isBusy => _isBusy;

  bool _isSignedIn = false;
  bool get isSignedIn => _isSignedIn;

  String? _userEmail;
  String? get userEmail => _userEmail;

  List<DriveBackupFile> _backups = const [];
  List<DriveBackupFile> get backups => _backups;

  BackupProvider() {
    _drive = GoogleDriveService(_signIn);
    // Restore a previous session quietly on startup.
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    try {
      final account = await _signIn.tryRestoreSession();
      if (account != null) {
        _isSignedIn = true;
        _userEmail = account.email;
        notifyListeners();
      }
    } catch (e) {
      debugPrint('restore session: $e');
    }
  }

  void _clearError() {
    if (_error != null) _error = null;
  }

  void _setError(String message) {
    _error = message;
    debugPrint('BackupProvider error: $message');
  }

  /// Sign in using the native Google account picker.
  /// Returns true on success, false on user-cancel (which is not an error).
  Future<bool> signIn() async {
    _clearError();
    _isBusy = true;
    notifyListeners();
    try {
      final account = await _signIn.signIn();
      _isSignedIn = true;
      _userEmail = account.email;
      notifyListeners();
      return true;
    } on DriveAuthException catch (e) {
      // Cancelled is expected — don't surface as a scary error.
      if (e.reason != AuthReason.cancelled) {
        _setError(e.message);
      }
      return false;
    } catch (e) {
      _setError('تعذّر تسجيل الدخول: $e');
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    _clearError();
    _isBusy = true;
    notifyListeners();
    try {
      await _signIn.signOut();
    } catch (e) {
      debugPrint('signOut: $e');
    }
    _isSignedIn = false;
    _userEmail = null;
    _backups = const [];
    _drive.invalidateCache();
    notifyListeners();
    _isBusy = false;
    notifyListeners();
  }

  /// Upload the current local database to the user's Drive.
  /// Returns true on success.
  Future<bool> uploadBackup() async {
    _clearError();
    _isBusy = true;
    notifyListeners();
    try {
      final dbPath = await DatabaseHelper.instance.getDatabaseBackupPath();
      if (dbPath == null) {
        _setError('لم يتم العثور على قاعدة البيانات المحلية');
        return false;
      }

      final fileId = await _drive.uploadBackup(File(dbPath));

      // Remember the id so we can prune old backups later if desired.
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('last_drive_backup_id', fileId);

      // Refresh the visible list to include the new backup.
      await refreshBackups();
      return true;
    } on NoInternetException catch (e) {
      _setError(e.message);
      return false;
    } on DriveAuthException catch (e) {
      _isSignedIn = false;
      _setError(e.message);
      return false;
    } catch (e) {
      _setError('فشل رفع النسخة الاحتياطية: $e');
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<void> refreshBackups() async {
    _clearError();
    _isBusy = true;
    notifyListeners();
    try {
      _backups = await _drive.listBackups();
    } on NoInternetException catch (e) {
      _setError(e.message);
    } on DriveAuthException catch (e) {
      _isSignedIn = false;
      _setError(e.message);
    } catch (e) {
      _setError('تعذّر تحميل قائمة النسخ الاحتياطية: $e');
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  /// Download a backup from Drive and restore it over the local database.
  /// The caller is responsible for confirming with the user first, since
  /// this replaces all local data.
  ///
  /// Returns true on success (the UI then asks the user to restart).
  Future<bool> downloadAndRestore(DriveBackupFile file) async {
    _clearError();
    _isBusy = true;
    notifyListeners();
    try {
      final localPath = await _drive.downloadBackup(file.id, file.name);
      final ok = await DatabaseHelper.instance.importDatabase(localPath);
      if (!ok) {
        _setError('فشل استيراد قاعدة البيانات');
        return false;
      }
      return true;
    } on NoInternetException catch (e) {
      _setError(e.message);
      return false;
    } on DriveAuthException catch (e) {
      _isSignedIn = false;
      _setError(e.message);
      return false;
    } catch (e) {
      _setError('فشل الاستعادة: $e');
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<bool> deleteBackup(DriveBackupFile file) async {
    _clearError();
    _isBusy = true;
    notifyListeners();
    try {
      await _drive.deleteBackup(file.id);
      _backups = _backups.where((b) => b.id != file.id).toList();
      notifyListeners();
      return true;
    } on NoInternetException catch (e) {
      _setError(e.message);
      return false;
    } on DriveAuthException catch (e) {
      _isSignedIn = false;
      _setError(e.message);
      return false;
    } catch (e) {
      _setError('فشل حذف النسخة: $e');
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }
}
