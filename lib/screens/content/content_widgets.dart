import 'package:flutter/material.dart';

import '../../core/theme.dart';

// Icerik ekranlarinin (kutuphane, bolum, kelime, tekrar) ortak kucuk parcalari. Renkler core/theme.dart sabit tablosundan.

/// 'UNKNOWN' ekranda 'Seviyesiz'.
String levelLabel(String level) => level == 'UNKNOWN' ? 'Seviyesiz' : level;

/// CEFR seviye rozeti: sabit renk tablosu (docs/05), yazi beyaz.
class LevelBadge extends StatelessWidget {
  const LevelBadge(this.level, {super.key, this.prefix = ''});
  final String level;

  /// 'Zorluk ' gibi on ek (rozetin icinde).
  final String prefix;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: cefrColors[level] ?? AppColors.muted, borderRadius: BorderRadius.circular(6)),
      child: Text(
        '$prefix${levelLabel(level)}',
        style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
  }
}

/// Seviye dagilimi: her seviye icin sayi + oranli cubuk. Yuzde gosterilmez (VocabTV kurali: 'X kelime').
class LevelDistribution extends StatelessWidget {
  const LevelDistribution({super.key, required this.counts, required this.levels});
  final Map<String, int> counts;
  final List<String> levels;

  @override
  Widget build(BuildContext context) {
    final max = levels.fold<int>(0, (m, l) => (counts[l] ?? 0) > m ? counts[l]! : m);
    return Column(
      children: [
        for (final l in levels)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              children: [
                SizedBox(
                  width: 76,
                  child: Align(alignment: Alignment.centerLeft, child: LevelBadge(l)),
                ),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: max == 0 ? 0 : (counts[l] ?? 0) / max,
                      minHeight: 10,
                      color: cefrColors[l] ?? AppColors.muted,
                      backgroundColor: AppColors.muted.withValues(alpha: 0.15),
                    ),
                  ),
                ),
                SizedBox(width: 56, child: Text('${counts[l] ?? 0}', textAlign: TextAlign.right)),
              ],
            ),
          ),
      ],
    );
  }
}

/// Basligi ve sayisi olan kucuk bilgi kutusu (ozet satirlari).
class StatTile extends StatelessWidget {
  const StatTile({super.key, required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 2),
            Text(label),
          ],
        ),
      ),
    );
  }
}

/// Ozet kutularini dar ekranda 2, genis ekranda 4 sutun dizer (360 px'te tasmasin).
class StatGrid extends StatelessWidget {
  const StatGrid({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final columns = box.maxWidth >= 520 ? 4 : 2;
        final width = (box.maxWidth - (columns - 1) * 8) / columns;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [for (final c in children) SizedBox(width: width, child: c)],
        );
      },
    );
  }
}

const _months = ['Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz', 'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara'];

/// 'YYYY-MM-DD' -> '25 Ara' (intl tarih verisi yuklemeden).
String shortDate(String iso) {
  final parts = iso.split('-');
  if (parts.length != 3) return iso;
  final m = int.tryParse(parts[1]) ?? 0;
  final d = int.tryParse(parts[2]) ?? 0;
  return m >= 1 && m <= 12 ? '$d ${_months[m - 1]}' : iso;
}

/// scheduler.describeInterval ('<1m', '10m', '2h', '1d', '3.2mo', '1.4y') -> Turkce kisa yazi.
String intervalLabel(String s) {
  if (s == '<1m') return '<1 dk';
  final m = RegExp(r'^([\d.]+)(mo|m|h|d|y)$').firstMatch(s);
  if (m == null) return s;
  final unit = switch (m[2]) {
    'm' => 'dk',
    'h' => 'sa',
    'd' => 'gün',
    'mo' => 'ay',
    _ => 'yıl',
  };
  return '${m[1]} $unit';
}

/// Kart durumunun Turkce adi.
String cardStateLabel(String state) => switch (state) {
  'new' => 'Yeni',
  'learning' => 'Öğreniliyor',
  'review' => 'Tekrarda',
  _ => 'Yeniden öğreniliyor',
};
