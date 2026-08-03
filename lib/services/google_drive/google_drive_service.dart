import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'google_drive_exceptions.dart';
import 'google_sign_in_service.dart';

/// A single backup file in the user's Drive.
class DriveBackupFile {
  final String id;
  final String name;
  final DateTime? modifiedTime;
  final int? sizeBytes;

  const DriveBackupFile({
    required this.id,
    required this.name,
    this.modifiedTime,
    this.sizeBytes,
  });
}

/// Dedicated Google Drive service. All methods are async and run their
/// network I/O off the UI thread (HTTP calls are non-blocking). Callers
/// (the provider) surface a busy flag so the UI can show a spinner.
///
/// Folder layout: everything lives under a single app-owned folder named
/// [_folderName]. With the `drive.file` scope, the app can only ever see
/// files it created itself, so each user's backups are fully isolated.
class GoogleDriveService {
  static const String _folderName = 'MyApp Backups';
  static const String _dbMimeType = 'application/octet-stream';
  static const String _folderMimeType =
      'application/vnd.google-apps.folder';

  final GoogleSignInService _auth;

  // Cached folder id for the lifetime of the service instance.
  String? _folderId;

  GoogleDriveService(this._auth);

  /// Lazily builds an authenticated [drive.DriveApi].
  Future<drive.DriveApi> _driveApi() async {
    final http.Client client = await _auth.getAuthClient();
    return drive.DriveApi(client);
  }

  /// Wraps a network call, translating socket/DNS failures into
  /// [NoInternetException] and Drive API errors into [DriveApiException].
  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on NoInternetException {
      rethrow;
    } on DriveApiException {
      rethrow;
    } on drive.DetailedApiRequestError catch (e) {
      if (e.status == 401) {
        throw const DriveAuthException(
          reason: AuthReason.expired,
          message: 'انتهت صلاحية الجلسة، يرجى تسجيل الدخول مجدداً',
        );
      }
      throw DriveApiException(e.status ?? -1, e.message ?? 'خطأ في Google Drive');
    } on http.ClientException catch (e) {
      // Connection lost mid-request — surface as no-internet for clarity.
      throw NoInternetException('تعذّر الاتصال: ${e.message}');
    } on SocketException catch (e) {
      debugPrint('SocketException: $e');
      throw const NoInternetException();
    } on TimeoutException {
      throw const NoInternetException('انتهت مهلة الاتصال بالإنترنت');
    } catch (e) {
      debugPrint('unexpected Drive error: $e');
      throw DriveApiException(-1, 'حدث خطأ غير متوقع: $e');
    }
  }

  /// Finds (or creates) the app's backup folder. Reuses an existing id
  /// instead of querying every time.
  Future<String> _ensureFolder() async {
    if (_folderId != null) return _folderId!;

    final api = await _driveApi();

    final found = await _guard(() async {
      return api.files.list(
        q:
            "mimeType='$_folderMimeType' and name='$_folderName' and trashed=false",
        spaces: 'drive',
        $fields: 'files(id,name)',
      );
    });

    if (found.files != null && found.files!.isNotEmpty) {
      _folderId = found.files!.first.id;
      return _folderId!;
    }

    // Not found — create it.
    final folder = drive.File()
      ..name = _folderName
      ..mimeType = _folderMimeType;

    final created = await _guard(() => api.files.create(folder));
    _folderId = created.id;
    return _folderId!;
  }

  /// Uploads the given [dbFile] into the backup folder under a
  /// timestamped name. Returns the created file's id.
  Future<String> uploadBackup(File dbFile) async {
    return _guard(() async {
      final api = await _driveApi();
      final folderId = await _ensureFolder();

      final stamp = _timestamp(DateTime.now());
      final fileMetadata = drive.File()
        ..name = 'backup_$stamp.db'
        ..parents = [folderId];

      final media = drive.Media(
        dbFile.openRead(),
        dbFile.lengthSync(),
        contentType: _dbMimeType,
      );

      final created = await api.files.create(
        fileMetadata,
        uploadMedia: media,
        $fields: 'id',
      );
      return created.id ?? '';
    });
  }

  /// Lists all backups in the folder, newest first.
  Future<List<DriveBackupFile>> listBackups() async {
    return _guard(() async {
      final api = await _driveApi();
      final folderId = await _ensureFolder();

      final list = await api.files.list(
        q: "'$folderId' in parents and trashed=false",
        orderBy: 'modifiedTime desc',
        spaces: 'drive',
        $fields: 'files(id,name,size,modifiedTime)',
      );

      return (list.files ?? [])
          .map((f) => DriveBackupFile(
                id: f.id ?? '',
                name: f.name ?? '',
                modifiedTime: f.modifiedTime,
                sizeBytes: int.tryParse(f.size ?? ''),
              ))
          .where((f) => f.id.isNotEmpty && f.name.isNotEmpty)
          .toList();
    });
  }

  /// Downloads a backup into the app's temporary directory and returns the
  /// local path of the downloaded file.
  Future<String> downloadBackup(String fileId, String fileName) async {
    return _guard(() async {
      final api = await _driveApi();

      final media = await api.files.get(
        fileId,
        downloadOptions: drive.DownloadOptions.fullMedia,
      ) as drive.Media;

      final tempDir = await getTemporaryDirectory();
      final savePath = p.join(tempDir.path, 'restore_$fileName');
      final sink = File(savePath).openWrite();

      try {
        await for (final chunk in media.stream) {
          sink.add(chunk);
        }
      } finally {
        await sink.flush();
        await sink.close();
      }

      return savePath;
    });
  }

  /// Permanently deletes a backup file from the user's Drive.
  Future<void> deleteBackup(String fileId) async {
    return _guard(() async {
      final api = await _driveApi();
      await api.files.delete(fileId);
    });
  }

  /// Clears the cached folder id. Call after sign-out so a different
  /// account signing in next re-locates its own folder.
  void invalidateCache() {
    _folderId = null;
  }

  String _timestamp(DateTime t) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${t.year}-${two(t.month)}-${two(t.day)}_'
        '${two(t.hour)}-${two(t.minute)}-${two(t.second)}';
  }
}
