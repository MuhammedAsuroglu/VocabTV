/// Ogrencinin odev detayinda gordugu: odevin kelimeleri ve hangilerini bildigi.
class AssignmentWords {
  const AssignmentWords({required this.episodeTitle, required this.lemmas, required this.known});

  final String episodeTitle;

  /// Alfabetik.
  final List<String> lemmas;
  final Set<String> known;

  int get knownCount => lemmas.where(known.contains).length;
  int get total => lemmas.length;
}
