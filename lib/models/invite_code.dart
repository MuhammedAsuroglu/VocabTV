import 'dart:math';

import 'class_model_utils.dart';

/// `invite_codes/{kod}` (docs/04 #3). Belge kimligi kodun kendisi: katilan kisi tek okumayla (get) bulur,
/// kodlar listelenemez (kural: list yalnizca sahibine). Var olan kodun ustune yazmak kuralda reddedilir.
class InviteCode {
  const InviteCode({
    required this.code,
    required this.type,
    required this.targetId,
    required this.ownerId,
    required this.label,
    this.createdAt,
  });

  final String code;

  /// [typeClass] ya da [typeObserver].
  final String type;

  /// type=class ise classId, type=observer ise ogrenci uid.
  final String targetId;
  final String ownerId;

  /// Kodu giren kisi neye katildigini onceden gorsun diye sinif adi (kopya).
  final String label;
  final DateTime? createdAt;

  static const fType = 'type';
  static const fTargetId = 'targetId';
  static const fOwnerId = 'ownerId';
  static const fLabel = 'label';
  static const fCreatedAt = 'createdAt';

  static const typeClass = 'class';
  static const typeObserver = 'observer';

  /// Karisan harfler yok: 0/O ve 1/I tahtadan okunurken birbirine benziyor (modules/sinif-ve-odev.md).
  static const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  static const length = 6;

  static final _random = Random.secure();

  /// Rastgele 6 karakterlik kod. Cakisma kontrolu repository'de (var olan kod yeniden denenir).
  static String generate([Random? random]) {
    final r = random ?? _random;
    return List.generate(length, (_) => alphabet[r.nextInt(alphabet.length)]).join();
  }

  /// Kullanicinin yazdigini kod bicimine getirir: bosluk/tire atilir, buyuk harf. Kucuk 'o'/'i' yazilirsa
  /// kodda zaten olmayan harfler oldugu icin isWellFormed yakalar.
  static String normalize(String input) => input.toUpperCase().replaceAll(RegExp(r'[\s-]'), '');

  static bool isWellFormed(String code) => code.length == length && code.split('').every((c) => alphabet.contains(c));

  factory InviteCode.fromMap(String code, Map<String, dynamic> map) => InviteCode(
    code: code,
    type: (map[fType] as String?) ?? '',
    targetId: (map[fTargetId] as String?) ?? '',
    ownerId: (map[fOwnerId] as String?) ?? '',
    label: (map[fLabel] as String?) ?? '',
    createdAt: dateOf(map[fCreatedAt]),
  );

  /// Sinif kodu; createdAt repository'de eklenir. label kuralda 1-100 karakter.
  static Map<String, dynamic> classCodeMap({required String classId, required String ownerId, required String label}) {
    final l = label.trim();
    return {fType: typeClass, fTargetId: classId, fOwnerId: ownerId, fLabel: l.length > 100 ? l.substring(0, 100) : l};
  }
}
