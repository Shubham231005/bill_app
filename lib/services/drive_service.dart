// ─────────────────────────────────────────────────────────────────────────────
// Google Drive Backup Service
// ─────────────────────────────────────────────────────────────────────────────
// SETUP (one-time, by Shubham):
//
// 1. Open https://console.cloud.google.com  (log in with dad's or your Gmail)
// 2. Create a new project → name "Balaji Enterprises Bills" → Create
// 3. Left menu: APIs & Services → Enabled APIs → + ENABLE APIS AND SERVICES
//    Search "Google Drive API" → Select → Enable
// 4. APIs & Services → OAuth consent screen
//    → External → CREATE
//    → App name: "Balaji Enterprises Bills"
//    → User support email: your Gmail
//    → Developer contact email: your Gmail
//    → SAVE AND CONTINUE (skip Scopes, skip Test users) → BACK TO DASHBOARD
// 5. APIs & Services → Credentials → + CREATE CREDENTIALS → OAuth client ID
//    → Application type: Android
//    → Name: "Balaji App Android"
//    → Package name: com.billapp.bill_app
//    → SHA-1 certificate fingerprint:
//       Run in PowerShell on this PC:
//         keytool -list -v -alias androiddebugkey -keystore "$env:USERPROFILE\.android\debug.keystore" -storepass android
//       Copy the SHA-1 line (e.g. A1:B2:C3:...)
//    → CREATE
// 6. No download needed — done!
//
// Then rebuild the APK and install on the phone.
// Tap the gear icon → Connect Google Account → sign in with Gmail.
// After that, every new bill automatically uploads to
// Google Drive → "Balaji Enterprises Bills/Year/Month/Party/"
// ─────────────────────────────────────────────────────────────────────────────

import 'dart:io';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as ga;
import 'package:http/http.dart' as http;

class DriveService {
  static final _signIn = GoogleSignIn(
    scopes: [ga.DriveApi.driveFileScope],
  );

  static GoogleSignInAccount? _currentUser;

  static bool get isSignedIn => _currentUser != null;
  static String? get userEmail => _currentUser?.email;

  /// Call once on app start — silently restores the previously signed-in account.
  static Future<void> tryRestoreSignIn() async {
    try {
      _currentUser = await _signIn.signInSilently();
    } catch (_) {}
  }

  /// Interactive sign-in sheet. Returns true if successful.
  static Future<bool> signIn() async {
    try {
      _currentUser = await _signIn.signIn();
      return _currentUser != null;
    } catch (_) {
      return false;
    }
  }

  static Future<void> signOut() async {
    await _signIn.signOut();
    _currentUser = null;
  }

  /// Uploads [pdfFile] into Drive folder hierarchy:
  ///   Balaji Enterprises Bills / [year] / [month] / [party] /
  ///
  /// Returns the Drive file id on success, null on any error (e.g. offline).
  static Future<String?> uploadBillPdf(
    File pdfFile, {
    required String year,
    required String month,
    required String party,
  }) async {
    if (_currentUser == null) return null;
    try {
      final headers = await _currentUser!.authHeaders;
      final client = _HeaderClient(headers);
      final api = ga.DriveApi(client);

      final rootId =
          await _findOrCreate(api, 'Balaji Enterprises Bills', null);
      final yearId = await _findOrCreate(api, year, rootId);
      final monthId = await _findOrCreate(api, month, yearId);
      final partyId = await _findOrCreate(api, party, monthId);

      // Remove illegal characters from filename just in case
      final fileName =
          pdfFile.path.split(Platform.pathSeparator).last;
      final meta = ga.File()
        ..name = fileName
        ..parents = [partyId];
      final media =
          ga.Media(pdfFile.openRead(), await pdfFile.length());
      final result =
          await api.files.create(meta, uploadMedia: media);
      client.close();
      return result.id;
    } catch (_) {
      return null;
    }
  }

  // ── helpers ──────────────────────────────────────────────────────────────

  static Future<String> _findOrCreate(
      ga.DriveApi api, String name, String? parentId) async {
    final safe = name.replaceAll("'", "\\'");
    final q = StringBuffer(
        "mimeType='application/vnd.google-apps.folder' and name='$safe' and trashed=false");
    if (parentId != null) q.write(" and '$parentId' in parents");

    final list = await api.files
        .list(q: q.toString(), spaces: 'drive', $fields: 'files(id)');
    if (list.files?.isNotEmpty == true) return list.files!.first.id!;

    final folder = ga.File()
      ..name = name
      ..mimeType = 'application/vnd.google-apps.folder';
    if (parentId != null) folder.parents = [parentId];
    final created = await api.files.create(folder);
    return created.id!;
  }
}

/// Injects Google auth headers into every outgoing HTTP request.
class _HeaderClient extends http.BaseClient {
  final Map<String, String> _headers;
  final _inner = http.Client();

  _HeaderClient(this._headers);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) =>
      _inner.send(request..headers.addAll(_headers));

  @override
  void close() {
    _inner.close();
    super.close();
  }
}
