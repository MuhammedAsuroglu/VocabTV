// Ortak bicimleme. intl'nin Turkce verisi acilista yuklenmedigi icin elle yazildi.

String _two(int v) => v.toString().padLeft(2, '0');

/// 25.12.2026 14:05; zaman henuz yoksa bos.
String formatDateTime(DateTime? d) =>
    d == null ? '' : '${_two(d.day)}.${_two(d.month)}.${d.year} ${_two(d.hour)}:${_two(d.minute)}';
