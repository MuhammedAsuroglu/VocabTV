import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../core/auth_errors.dart';
import '../core/collections.dart';
import '../core/roles.dart';
import '../models/app_user.dart';
import '../models/user_settings.dart';
import 'auth_repository.dart';

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository(this._auth, this._db);

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  @override
  Stream<String?> authStateChanges() => _auth.authStateChanges().map((u) => u?.uid);

  @override
  Future<void> signIn({required String email, required String password}) async {
    await _guard(() => _auth.signInWithEmailAndPassword(email: email.trim(), password: password));
  }

  @override
  Future<void> register({
    required String email,
    required String password,
    required String displayName,
    required AppRole role,
  }) async {
    // Kural da reddeder ama istemcide erken durmak gereksiz Auth hesabi acilmasini onler.
    if (!role.selfRegisterable) throw AuthFailure('permission-denied', authErrorMessage('permission-denied'));
    final cred = await _guard(() => _auth.createUserWithEmailAndPassword(email: email.trim(), password: password));
    final user = cred.user!;
    final profile = AppUser(
      uid: user.uid,
      email: user.email ?? email.trim(),
      displayName: displayName.trim(),
      role: role,
      active: true,
    );
    try {
      final batch = _db.batch();
      batch.set(_db.collection(Collections.users).doc(user.uid), {
        ...profile.toCreateMap(),
        AppUser.fCreatedAt: FieldValue.serverTimestamp(),
        AppUser.fUpdatedAt: FieldValue.serverTimestamp(),
      });
      batch.set(_db.collection(Collections.userSettings).doc(user.uid), UserSettings.defaults.toMap());
      await batch.commit();
    } on FirebaseException catch (e) {
      // Profilsiz Auth hesabi kalmasin: sonraki giriste 'profil yok' hatasina dusmesin (docs/06).
      await user.delete().catchError((_) {});
      throw AuthFailure(e.code, authErrorMessage(e.code));
    }
  }

  @override
  Future<void> signOut() => _auth.signOut();

  @override
  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      // Kayitli olmayan e-posta icin de basarili gibi davran: hesap varligi sizdirilmaz (docs/06).
      if (e.code == 'user-not-found') return;
      throw AuthFailure(e.code, authErrorMessage(e.code));
    }
  }

  @override
  Future<AppUser?> loadProfile(String uid) async {
    try {
      final snap = await _db.collection(Collections.users).doc(uid).get();
      final data = snap.data();
      if (data == null) return null;
      return AppUser.fromMap(uid, data);
    } on FirebaseException catch (e) {
      throw AuthFailure(e.code, authErrorMessage(e.code));
    }
  }

  @override
  Stream<AppUser?> watchProfile(String uid) => _db
      .collection(Collections.users)
      .doc(uid)
      .snapshots()
      // Onbellekte henuz olmayan belge 'silinmis' sanilmasin: null yalnizca sunucudan gelirse gecerli.
      .where((s) => s.exists || !s.metadata.isFromCache)
      .map((s) => s.data() == null ? null : AppUser.fromMap(uid, s.data()!))
      .handleError((Object _) {});

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(e.code, authErrorMessage(e.code));
    }
  }
}
