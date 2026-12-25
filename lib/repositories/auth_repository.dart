import '../core/roles.dart';
import '../models/app_user.dart';

/// Kimlik dogrulama sozlesmesi. Ekranlar ve provider'lar yalnizca bunu gorur; testlerde sahtesi verilir.
/// Butun yontemler hata durumunda AuthFailure firlatir.
abstract class AuthRepository {
  /// Oturumdaki kullanicinin uid'i; cikista null.
  Stream<String?> authStateChanges();

  Future<void> signIn({required String email, required String password});

  /// Auth hesabi + users/{uid} + user_settings/{uid}. Profil yazilamazsa Auth hesabi geri silinir.
  Future<void> register({
    required String email,
    required String password,
    required String displayName,
    required AppRole role,
  });

  Future<void> signOut();

  Future<void> sendPasswordReset(String email);

  /// users/{uid}; dokuman yoksa ya da rol taninmiyorsa null.
  Future<AppUser?> loadProfile(String uid);

  /// Profil degisince yeni hali (admin rolu degistirdi / hesabi pasif yapti). Hata yaymaz.
  Stream<AppUser?> watchProfile(String uid);
}
