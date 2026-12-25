import 'package:cloud_firestore/cloud_firestore.dart';

/// `audit_logs/{id}` (docs/04 #22): yalnizca eklenir, degistirilemez.
class AuditEntry {
  const AuditEntry({
    required this.id,
    required this.actorId,
    required this.action,
    required this.targetPath,
    required this.details,
    this.at,
  });

  final String id;
  final String actorId;
  final String action;
  final String targetPath;
  final String details;
  final DateTime? at;

  static const fActorId = 'actorId';
  static const fAction = 'action';
  static const fTargetPath = 'targetPath';
  static const fDetails = 'details';
  static const fAt = 'at';

  static const roleChange = 'role_change';
  static const deactivate = 'deactivate';
  static const activate = 'activate';
  static const permsChange = 'perms_change';
  static const lexiconEdit = 'lexicon_edit';
  static const lexiconDelete = 'lexicon_delete';
  static const translationEdit = 'translation_edit';
  static const translationDelete = 'translation_delete';

  /// Ekranda gorunen adlar (suzgec de bu listeden).
  static const actionLabels = {
    roleChange: 'Rol değişikliği',
    deactivate: 'Hesap pasifleştirme',
    activate: 'Hesap etkinleştirme',
    permsChange: 'Yetki değişikliği',
    lexiconEdit: 'Sözlük düzenleme',
    lexiconDelete: 'Sözlükten silme',
    translationEdit: 'Çeviri düzenleme',
    translationDelete: 'Çeviri silme',
  };

  factory AuditEntry.fromMap(String id, Map<String, dynamic> map) => AuditEntry(
        id: id,
        actorId: map[fActorId] as String? ?? '',
        action: map[fAction] as String? ?? '',
        targetPath: map[fTargetPath] as String? ?? '',
        details: map[fDetails] as String? ?? '',
        at: (map[fAt] as Timestamp?)?.toDate(),
      );

  static Map<String, dynamic> createMap({
    required String actorId,
    required String action,
    required String targetPath,
    required String details,
  }) =>
      {
        fActorId: actorId,
        fAction: action,
        fTargetPath: targetPath,
        fDetails: details,
        fAt: FieldValue.serverTimestamp(),
      };
}
