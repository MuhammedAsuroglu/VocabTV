import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/collections.dart';
import '../models/class_member.dart';
import '../models/invite_code.dart';

/// Kodla katilmada kullaniciya gosterilecek Turkce neden. Ekran mesaji dogrudan gosterir.
class JoinFailure implements Exception {
  const JoinFailure(this.message);
  final String message;

  static const malformed = JoinFailure('Kod 6 karakter olmalı (harf ve rakam). Tahtadaki kodu kontrol et.');
  static const notFound = JoinFailure('Bu kod bulunamadı ya da kapatılmış. Öğretmeninden yeni kodu iste.');
  static const notClassCode = JoinFailure('Bu kod bir sınıf kodu değil. Öğretmeninin verdiği kodu yaz.');
  static const alreadyMember = JoinFailure('Bu sınıfa zaten katıldın.');

  @override
  String toString() => message;
}

/// Kod uretmek defalarca cakisti (cok dusuk olasilik; 32^6 ~ 1 milyar kod).
class CodeGenerationFailure implements Exception {
  const CodeGenerationFailure();
  @override
  String toString() => 'Kod üretilemedi. Tekrar dene.';
}

/// `invite_codes` (type=class) ve kodla `class_members` olusturma.
/// Kural notlari (firestore.rules):
/// - kod tek tek okunur (get: aktif herkes), listelemede sorgu ownerId == uid icermeli;
/// - var olan kodun ustune yazmak 'update' sayilir ve reddedilir: bu yuzden yazmadan once get ile bakilir,
///   yaris durumunda yazma reddedilirse yeni kodla tekrar denenir;
/// - katilma: class_members/{classId}_{uid} yazilirken kural kodun turunu ve hedefini get ile denetler.
class InviteCodeRepository {
  InviteCodeRepository(this._db, {String Function()? generator, this.maxTries = 8})
    : _generate = generator ?? InviteCode.generate;

  final FirebaseFirestore _db;
  final String Function() _generate;
  final int maxTries;

  CollectionReference<Map<String, dynamic>> get _col => _db.collection(Collections.inviteCodes);
  CollectionReference<Map<String, dynamic>> get _members => _db.collection(Collections.classMembers);

  Future<InviteCode?> get(String code) async {
    final snap = await _col.doc(code).get();
    final data = snap.data();
    return data == null ? null : InviteCode.fromMap(code, data);
  }

  /// Sinif icin yeni kod. Ayni kod varsa (baska sinifin ya da veli kodu) yeni kod uretip tekrar dener.
  Future<String> createClassCode({required String classId, required String ownerId, required String label}) async {
    for (var i = 0; i < maxTries; i++) {
      final code = _generate();
      if (!InviteCode.isWellFormed(code)) continue;
      final ref = _col.doc(code);
      if ((await ref.get()).exists) continue;
      try {
        await ref.set({
          ...InviteCode.classCodeMap(classId: classId, ownerId: ownerId, label: label),
          InviteCode.fCreatedAt: FieldValue.serverTimestamp(),
        });
        return code;
      } on FirebaseException catch (e) {
        // get ile yazma arasinda baskasi ayni kodu aldiysa kural ustune yazmayi reddeder: yeni kodla dene.
        if (e.code != 'permission-denied') rethrow;
      }
    }
    throw const CodeGenerationFailure();
  }

  /// Ogretmenin bu sinif icin actigi kodlar (normalde bir tane). Sorgu ownerId icermeli (kural: list).
  Stream<List<InviteCode>> watchClassCodes({required String ownerId, required String classId}) =>
      _classCodeQuery(ownerId, classId).snapshots().map(_classCodeList);

  Query<Map<String, dynamic>> _classCodeQuery(String ownerId, String classId) =>
      _col.where(InviteCode.fOwnerId, isEqualTo: ownerId).where(InviteCode.fTargetId, isEqualTo: classId);

  List<InviteCode> _classCodeList(QuerySnapshot<Map<String, dynamic>> q) => [
    for (final d in q.docs)
      if (d.data()[InviteCode.fType] == InviteCode.typeClass) InviteCode.fromMap(d.id, d.data()),
  ];

  /// snapshots().first degil get(): ilk olay onbellekten eksik gelirse silinmeyen eski kod gecerli kalirdi.
  Future<List<InviteCode>> _classCodes(String ownerId, String classId) async =>
      _classCodeList(await _classCodeQuery(ownerId, classId).get());

  /// Yeni kod uretir, sonra eskileri siler: sinif arada kodsuz kalmaz. Eski kodla artik katilinamaz,
  /// mevcut uyeler kalir.
  Future<String> renewClassCode({required String classId, required String ownerId, required String label}) async {
    final old = await _classCodes(ownerId, classId);
    final code = await createClassCode(classId: classId, ownerId: ownerId, label: label);
    for (final c in old) {
      await _col.doc(c.code).delete();
    }
    return code;
  }

  /// Katilimi kapatir (kodlari siler). Uyeler sinifta kalir.
  Future<void> closeClassCodes({required String classId, required String ownerId}) async {
    for (final c in await _classCodes(ownerId, classId)) {
      await _col.doc(c.code).delete();
    }
  }

  /// Katilma onizlemesi: kod gecerliyse kodu doner (label = sinif adi). Hata [JoinFailure].
  Future<InviteCode> lookupClassCode(String input) async {
    final code = InviteCode.normalize(input);
    if (!InviteCode.isWellFormed(code)) throw JoinFailure.malformed;
    final invite = await get(code);
    if (invite == null) throw JoinFailure.notFound;
    if (invite.type != InviteCode.typeClass) throw JoinFailure.notClassCode;
    return invite;
  }

  /// Ogrenci kendini sinifa ekler. Kodu yeniden okur (onizlemeden sonra kapatilmis olabilir).
  /// Zaten uyeyse JoinFailure.alreadyMember: var olan uyelik belgesine yazmak kuralda 'update' sayilip
  /// reddedilirdi ve kullanici anlamsiz bir 'yetki yok' gorurdu. Uyelik get ile degil sorguyla bakilir:
  /// olmayan belgeye get, kuraldaki resource.data yuzunden reddedilir.
  Future<ClassMember> joinClass({required String code, required String studentId, required String studentName}) async {
    final invite = await lookupClassCode(code);
    final mine = await _members.where(ClassMember.fStudentId, isEqualTo: studentId).get();
    if (mine.docs.any((d) => d.data()[ClassMember.fClassId] == invite.targetId)) throw JoinFailure.alreadyMember;
    final member = ClassMember(
      classId: invite.targetId,
      studentId: studentId,
      studentName: studentName,
      code: invite.code,
    );
    try {
      await _members.doc(member.id).set({
        ...ClassMember.createMap(
          classId: member.classId,
          studentId: studentId,
          studentName: studentName,
          code: invite.code,
        ),
        ClassMember.fJoinedAt: FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (e) {
      // Kod okunduktan hemen sonra kapatildiysa kural reddeder.
      if (e.code == 'permission-denied') throw JoinFailure.notFound;
      rethrow;
    }
    return member;
  }
}
