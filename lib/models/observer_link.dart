import 'package:cloud_firestore/cloud_firestore.dart';

/// Veli baglanti kodu: `invite_codes/{kod}` icinde type == observer (docs/04 #3).
class ObserverInvite {
  const ObserverInvite({required this.code, required this.studentId, required this.label});

  final String code;
  final String studentId;

  /// Ogrencinin adi: veli neye baglandigini onceden gorsun.
  final String label;

  static const fType = 'type';
  static const fTargetId = 'targetId';
  static const fOwnerId = 'ownerId';
  static const fLabel = 'label';
  static const fCreatedAt = 'createdAt';
  static const type = 'observer';

  /// Kod baska turdense (sinif kodu) null.
  static ObserverInvite? fromMap(String code, Map<String, dynamic> map) => map[fType] != type
      ? null
      : ObserverInvite(code: code, studentId: map[fTargetId] as String? ?? '', label: map[fLabel] as String? ?? '');

  static Map<String, dynamic> createMap({required String studentId, required String label}) => {
        fType: type,
        fTargetId: studentId,
        fOwnerId: studentId,
        fLabel: label,
        fCreatedAt: FieldValue.serverTimestamp(),
      };
}

/// `observer_links/{veliUid}_{ogrenciUid}` (docs/04 #6).
class ObserverLink {
  const ObserverLink({
    required this.observerId,
    required this.studentId,
    required this.studentName,
    this.code = '',
    this.createdAt,
  });

  final String observerId;
  final String studentId;
  final String studentName;

  /// Baglanirken kullanilan kod: baglanti kaldirilinca bu kod da silinir.
  final String code;
  final DateTime? createdAt;

  String get id => '${observerId}_$studentId';

  static const fObserverId = 'observerId';
  static const fStudentId = 'studentId';
  static const fStudentName = 'studentName';
  static const fCode = 'code';
  static const fCreatedAt = 'createdAt';

  factory ObserverLink.fromMap(Map<String, dynamic> map) => ObserverLink(
        observerId: map[fObserverId] as String? ?? '',
        studentId: map[fStudentId] as String? ?? '',
        studentName: map[fStudentName] as String? ?? '',
        code: map[fCode] as String? ?? '',
        createdAt: (map[fCreatedAt] as Timestamp?)?.toDate(),
      );

  /// Kural kodu dogrular: type observer ve targetId == studentId.
  static Map<String, dynamic> createMap({required String observerId, required ObserverInvite invite}) => {
        fObserverId: observerId,
        fStudentId: invite.studentId,
        fStudentName: invite.label,
        fCode: invite.code,
        fCreatedAt: FieldValue.serverTimestamp(),
      };
}
