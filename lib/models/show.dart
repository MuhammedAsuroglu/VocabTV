import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;

/// `shows` dokumani (docs/04 #7): dizi / film / metin koleksiyonu. Alanlar firestore.rules shows onlyKeys ile BIREBIR.
class Show {
  const Show({required this.id, required this.title, required this.kind, required this.ownerId, this.createdAt});

  final String id;
  final String title;

  /// 'series' | 'movie' | 'text' (kural bu uc degeri kabul eder).
  final String kind;
  final String ownerId;
  final DateTime? createdAt;

  static const fTitle = 'title';
  static const fKind = 'kind';
  static const fOwnerId = 'ownerId';
  static const fCreatedAt = 'createdAt';

  static const kinds = ['series', 'movie', 'text'];

  /// Ekranda gorunen tur adi.
  static String kindLabel(String kind) => switch (kind) {
    'series' => 'Dizi',
    'movie' => 'Film',
    _ => 'Metin',
  };

  factory Show.fromMap(String id, Map<String, dynamic> map) => Show(
    id: id,
    title: (map[fTitle] as String?) ?? '',
    kind: kinds.contains(map[fKind]) ? map[fKind] as String : 'text',
    ownerId: (map[fOwnerId] as String?) ?? '',
    createdAt: (map[fCreatedAt] as Timestamp?)?.toDate(),
  );

  /// Olusturma alanlari; createdAt'i repository ekler (serverTimestamp).
  static Map<String, dynamic> createMap({required String title, required String kind, required String ownerId}) => {
    fTitle: title,
    fKind: kind,
    fOwnerId: ownerId,
  };
}
