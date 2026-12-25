import 'package:cloud_firestore/cloud_firestore.dart';

// Sinif/odev modellerinin ortak kucuk yardimcilari. Firestore zaman alanlari okunurken Timestamp gelir;
// serverTimestamp ile yazilan alan yerel onbellekte bir an null olabilir (bekleyen yazma), bu yuzden null kabul.

DateTime? dateOf(Object? value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  return null;
}

/// Turkce adlarda buyuk/kucuk harf farki siralamayi bozmasin diye kucuk harfle karsilastirir.
int compareNames(String a, String b) => a.toLowerCase().compareTo(b.toLowerCase());

/// Ekranda gun.ay.yil (intl yerel verisi yuklemeden; testte ve cihazda ayni sonuc).
String formatDay(DateTime d) => '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';
