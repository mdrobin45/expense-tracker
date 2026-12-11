import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'firebase_config.dart';

/// The Google account that backups go to.
class CloudAccount {
  const CloudAccount({required this.uid, required this.email, this.name});

  final String uid;
  final String email;
  final String? name;
}

/// Everything stored in the cloud for one account.
class CloudData {
  const CloudData({
    required this.settings,
    required this.expenses,
    required this.incomes,
  });

  /// Profile, budget, limits and preferences. Null if nothing was saved yet.
  final Map<String, dynamic>? settings;
  final List<Map<String, dynamic>> expenses;
  final List<Map<String, dynamic>> incomes;
}

/// What [AppState] needs from a backup backend. [FirebaseBackup] is the real
/// one; tests use a fake.
abstract class CloudBackup {
  /// The connected account, or null.
  CloudAccount? get account;

  /// Asks the user to pick a Google account and signs in to Firebase with it.
  /// [chooseAccount] forgets the current account first, so the picker shows
  /// even if someone is already signed in. Returns null if they cancel.
  Future<CloudAccount?> connect({bool chooseAccount = false});

  Future<void> disconnect();

  Future<CloudData> fetch();

  /// Creates or replaces one record in [collection] ("expenses" or "incomes").
  Future<void> putRecord(
      String collection, String id, Map<String, dynamic> data);

  Future<void> deleteRecord(String collection, String id);

  Future<void> putSettings(Map<String, dynamic> settings);

  /// Makes the cloud match the given data exactly: writes every record and
  /// deletes records that are no longer on the device.
  Future<void> replaceAll({
    required Map<String, dynamic> settings,
    required Map<String, Map<String, dynamic>> expenses,
    required Map<String, Map<String, dynamic>> incomes,
  });

  /// Saves a full JSON copy of the data as a file.
  Future<void> uploadSnapshot(String json);

  /// Removes all cloud data and the Firebase user, then signs out.
  Future<void> deleteEverything();
}

/// Firebase implementation:
/// - Authentication: Google sign-in, then Firebase Auth.
/// - Database: Cloud Firestore, `users/{uid}` (settings) with
///   `expenses/{id}` and `incomes/{id}` subcollections.
/// - File storage: Cloud Storage, `backups/{uid}/latest.json`.
class FirebaseBackup implements CloudBackup {
  FirebaseBackup._();

  /// Starts Firebase. Returns null when this build has no Firebase
  /// configuration (see `.env`) or Firebase fails to start; the app then
  /// works on the device only.
  static Future<FirebaseBackup?> init() async {
    final options = FirebaseConfig.currentPlatform;
    if (options == null) {
      debugPrint('Firebase is not configured; backup is off.');
      return null;
    }
    try {
      await Firebase.initializeApp(options: options);
      await GoogleSignIn.instance.initialize(
        clientId: FirebaseConfig.googleClientId,
        serverClientId: FirebaseConfig.googleServerClientId,
      );
      return FirebaseBackup._();
    } catch (e) {
      debugPrint('Could not start Firebase: $e');
      return null;
    }
  }

  static const _snapshotFile = 'latest.json';

  FirebaseAuth get _auth => FirebaseAuth.instance;
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> get _userDoc {
    final user = _auth.currentUser;
    if (user == null) throw StateError('No backup account is connected.');
    return _db.collection('users').doc(user.uid);
  }

  @override
  CloudAccount? get account {
    final user = _auth.currentUser;
    if (user == null) return null;
    return CloudAccount(
      uid: user.uid,
      email: user.email ?? '',
      name: user.displayName,
    );
  }

  @override
  Future<CloudAccount?> connect({bool chooseAccount = false}) async {
    final google = GoogleSignIn.instance;
    if (chooseAccount) {
      try {
        await google.signOut();
      } catch (_) {
        // Nothing to sign out of.
      }
    }
    try {
      final googleUser = await google.authenticate();
      final credential = GoogleAuthProvider.credential(
        idToken: googleUser.authentication.idToken,
      );
      await _auth.signInWithCredential(credential);
      return account;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return null;
      rethrow;
    }
  }

  @override
  Future<void> disconnect() async {
    await _auth.signOut();
    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {
      // Already signed out.
    }
  }

  @override
  Future<CloudData> fetch() async {
    final doc = _userDoc;
    final settings = await doc.get();
    final expenses = await doc.collection('expenses').get();
    final incomes = await doc.collection('incomes').get();
    return CloudData(
      settings: settings.data(),
      expenses: [for (final d in expenses.docs) d.data()],
      incomes: [for (final d in incomes.docs) d.data()],
    );
  }

  @override
  Future<void> putRecord(
          String collection, String id, Map<String, dynamic> data) =>
      _userDoc.collection(collection).doc(id).set(data);

  @override
  Future<void> deleteRecord(String collection, String id) =>
      _userDoc.collection(collection).doc(id).delete();

  @override
  Future<void> putSettings(Map<String, dynamic> settings) =>
      _userDoc.set(settings, SetOptions(merge: true));

  @override
  Future<void> replaceAll({
    required Map<String, dynamic> settings,
    required Map<String, Map<String, dynamic>> expenses,
    required Map<String, Map<String, dynamic>> incomes,
  }) async {
    final doc = _userDoc;
    final writes = <void Function(WriteBatch batch)>[
      (batch) => batch.set(doc, settings),
    ];

    Future<void> collect(
        String name, Map<String, Map<String, dynamic>> local) async {
      final col = doc.collection(name);
      final existing = await col.get();
      for (final d in existing.docs) {
        if (!local.containsKey(d.id)) {
          writes.add((batch) => batch.delete(d.reference));
        }
      }
      local.forEach((id, data) {
        writes.add((batch) => batch.set(col.doc(id), data));
      });
    }

    await collect('expenses', expenses);
    await collect('incomes', incomes);

    // A Firestore batch holds at most 500 writes.
    for (var i = 0; i < writes.length; i += 400) {
      final batch = _db.batch();
      for (final write in writes.skip(i).take(400)) {
        write(batch);
      }
      await batch.commit();
    }
  }

  Reference _snapshotRef(String uid) =>
      FirebaseStorage.instance.ref('backups/$uid/$_snapshotFile');

  @override
  Future<void> uploadSnapshot(String json) async {
    final user = _auth.currentUser;
    if (user == null) return;
    await _snapshotRef(user.uid).putString(
      json,
      format: PutStringFormat.raw,
      metadata: SettableMetadata(contentType: 'application/json'),
    );
  }

  @override
  Future<void> deleteEverything() async {
    final user = _auth.currentUser;
    if (user == null) return;
    await replaceAll(settings: const {}, expenses: const {}, incomes: const {});
    await _userDoc.delete();
    try {
      await _snapshotRef(user.uid).delete();
    } on FirebaseException catch (e) {
      // No snapshot was uploaded yet.
      if (e.code != 'object-not-found') rethrow;
    }
    try {
      await user.delete();
    } on FirebaseAuthException catch (e) {
      // Firebase only deletes users who signed in recently. The data is
      // already gone, so signing out is enough.
      debugPrint('Could not delete the Firebase user: ${e.code}');
    }
    await disconnect();
  }
}
