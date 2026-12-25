import 'package:cloud_firestore/cloud_firestore.dart';

/// `notifications/{id}` (docs/04 #18). Alan adlari firestore.rules listesiyle BIREBIR.
class InboxItem {
  const InboxItem({
    required this.id,
    required this.userId,
    required this.fromId,
    required this.type,
    required this.title,
    required this.body,
    required this.read,
    this.createdAt,
  });

  final String id;
  final String userId;
  final String fromId;

  /// assignment | link | role | system (kural baska deger kabul etmez).
  final String type;
  final String title;
  final String body;
  final bool read;

  /// Sunucu zamani henuz donmediyse null.
  final DateTime? createdAt;

  static const fUserId = 'userId';
  static const fFromId = 'fromId';
  static const fType = 'type';
  static const fTitle = 'title';
  static const fBody = 'body';
  static const fRead = 'read';
  static const fCreatedAt = 'createdAt';

  factory InboxItem.fromMap(String id, Map<String, dynamic> map) => InboxItem(
        id: id,
        userId: map[fUserId] as String? ?? '',
        fromId: map[fFromId] as String? ?? '',
        type: map[fType] as String? ?? 'system',
        title: map[fTitle] as String? ?? '',
        body: map[fBody] as String? ?? '',
        read: map[fRead] == true,
        createdAt: (map[fCreatedAt] as Timestamp?)?.toDate(),
      );

  /// Yeni bildirim (her zaman okunmamis; kural read == false ister).
  static Map<String, dynamic> createMap({
    required String userId,
    required String fromId,
    required String type,
    required String title,
    required String body,
  }) =>
      {
        fUserId: userId,
        fFromId: fromId,
        fType: type,
        fTitle: title,
        fBody: body,
        fRead: false,
        fCreatedAt: FieldValue.serverTimestamp(),
      };
}
