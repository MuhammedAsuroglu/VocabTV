/// Arama icin sadelestirme: Turkce noktali/noktasiz i farki aramayi bosa dusurmesin.
String foldForSearch(String s) => s.replaceAll('İ', 'i').replaceAll('I', 'i').toLowerCase().replaceAll('ı', 'i');
