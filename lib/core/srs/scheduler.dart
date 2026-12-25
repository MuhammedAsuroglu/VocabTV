// Anki tarzi aralikli tekrar: VocabTV mobile/www/js/core/scheduler.js'in BIREBIR Dart karsiligi (o da masaustu scheduler.py'nin
// karsiligi; ayni senaryolarda ayni sonuc). Altin ornekler: test/fixtures/scheduler.json (VocabTV tools/mobile_fixtures.py ciktisindan alt kume).
// Kart bicimi de ayni (state, step, ease, interval, due, lapses, reps): kart JSON gibi bir Map; VocabTV ile ayni alan adlari,
// bilinmeyen alanlar (not, ceviri...) oldugu gibi tasinir. Zamanlar yerel saatle 'YYYY-MM-DDTHH:MM:SS' metinleri; gun sabah 04:00'te baslar.
// Saf Dart; Flutter import etmez.
//
// Sabitler TEK yerde: VocabTV shared/scheduler.json -> spec.dart (python tool/build_spec.py). Burada sayi YAZMA.

import 'dart:math' as math;

import 'spec.dart' as spec;

typedef Card = Map<String, dynamic>;
typedef SchedulerConfig = Map<String, Object?>;

const again = 1, hard = 2, good = 3, easy = 4;
const ratings = [again, hard, good, easy];
const rolloverHourValue = spec.rolloverHour;
const minEase = spec.minEase;
const learnAheadMinutes = spec.learnAheadMinutes;
const defaultConfig = spec.defaultConfig;
const legacyBoxDays = spec.legacyBoxDays;
const _ease = spec.easeChange;

String _pad(int n) => n.toString().padLeft(2, '0');

/// Yerel saat -> 'YYYY-MM-DDTHH:MM:SS' (JS fmt).
String fmt(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${_pad(d.month)}-${_pad(d.day)}T${_pad(d.hour)}:${_pad(d.minute)}:${_pad(d.second)}';

/// 'YYYY-MM-DD[THH:MM:SS]' -> yerel saat (JS parseDt). Saat yoksa gece yarisi.
/// JS'te bozuk metin 'Invalid Date' (NaN) verir ve karsilastirmalar sessizce false olur; Dart'ta FormatException atar.
DateTime parseDt(String s) {
  final cut = s.length > 19 ? s.substring(0, 19) : s;
  final parts = cut.split('T');
  final d = parts[0].split('-').map(int.parse).toList();
  final t = (parts.length > 1 ? parts[1] : '00:00:00').split(':').map(int.parse).toList();
  return DateTime(d[0], d[1], d[2], t[0], t[1], t[2]);
}

String _isoDay(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${_pad(d.month)}-${_pad(d.day)}';
DateTime _dayFromIso(String s) {
  final d = s.substring(0, math.min(10, s.length)).split('-').map(int.parse).toList();
  return DateTime(d[0], d[1], d[2]);
}

DateTime _addDays(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);
DateTime _addMinutes(DateTime d, num n) => DateTime.fromMillisecondsSinceEpoch(d.millisecondsSinceEpoch + (n * 60000).round());

/// JS Math.round: yarim YUKARI (-2.5 -> -2). Dart round() sifirdan uzaga yuvarlar (-2.5 -> -3).
int jsRound(num x) => (x + 0.5).floor();

int _daysBetween(DateTime a, DateTime b) =>
    jsRound((DateTime.utc(b.year, b.month, b.day).millisecondsSinceEpoch - DateTime.utc(a.year, a.month, a.day).millisecondsSinceEpoch) /
        86400000);

/// Calisma gunu (04:00'ten once dun sayilir) - gece yarisi tekrar yapan icin gun bolunmesin.
DateTime studyDay(DateTime now) {
  final d = DateTime.fromMillisecondsSinceEpoch(now.millisecondsSinceEpoch - rolloverHourValue * 3600000);
  return DateTime(d.year, d.month, d.day);
}

String studyDayIso(DateTime now) => _isoDay(studyDay(now));

SchedulerConfig _cfgOf(SchedulerConfig? config) => {...defaultConfig, ...?config};

// JS dogruluk kurali (0, null, '', false -> yanlis)
bool _truthy(Object? v) => !(v == null || v == false || v == 0 || v == '' || (v is double && v.isNaN));
num _num(Object? v) => v as num;
int _trunc(num x) => x.truncate();
List<num> _steps(Object? v) => (v as List).cast<num>();

const _states = ['new', 'learning', 'review', 'relearning'];

/// Kaydi zamanlayici alanlariyla tamamlar (eski Leitner kayitlari dahil) - scheduler.normalize. Girdi degismez.
Card normalize(Map<String, dynamic> entry, DateTime now) {
  final card = <String, dynamic>{...entry};
  if (_states.contains(card['state'])) {
    card['step'] ??= 0;
    card['ease'] ??= defaultConfig['starting_ease'];
    card['interval'] ??= 0;
    card['lapses'] ??= 0;
    card['reps'] ??= _truthy(card['reviews']) ? card['reviews'] : 0;
    return card;
  }
  final reviewed = _truthy(card['reviews']) || _truthy(card['box']) || _truthy(card['due']);
  card['lapses'] = _truthy(card['lapses']) ? card['lapses'] : 0;
  card['reps'] = _truthy(card['reviews']) ? card['reviews'] : 0;
  card['step'] = 0;
  card['ease'] = defaultConfig['starting_ease'];
  if (reviewed) {
    final rawBox = _truthy(card['box']) ? card['box'] : 0;
    final box = rawBox is num ? rawBox : num.tryParse('$rawBox') ?? double.nan; // JS Number(x)
    final at = math.min(box, legacyBoxDays.length - 1);
    card['state'] = 'review';
    // JS dizide tamsayi olmayan / eksi indeks undefined verir -> null
    card['interval'] = at is int || (at is double && at == at.truncateToDouble() && at.isFinite)
        ? (at >= 0 ? legacyBoxDays[at.toInt()] : null)
        : null;
    final due = _truthy(card['due']) ? '${card['due']}' : studyDayIso(now);
    card['due'] = due.substring(0, math.min(10, due.length));
  } else {
    card['state'] = 'new';
    card['interval'] = 0;
    card['due'] = null;
  }
  return card;
}

bool isAvailable(Card card, DateTime now) {
  if (card['state'] == 'new') return true;
  final due = card['due'] as String;
  if (card['state'] == 'review') return due.substring(0, math.min(10, due.length)).compareTo(studyDayIso(now)) <= 0;
  return !parseDt(due).isAfter(now);
}

num _constrain(num interval, num minimum, SchedulerConfig cfg) =>
    math.min(math.max(_trunc(interval * _num(cfg['interval_modifier'])), minimum), _num(cfg['max_interval']));

Card _graduate(Card card, DateTime today, SchedulerConfig cfg, bool easy) {
  num interval = card['state'] == 'relearning'
      ? _num(card['interval']) + (easy ? 1 : 0)
      : (easy ? _num(cfg['easy_interval']) : _num(cfg['graduating_interval']));
  interval = math.max(_num(cfg['min_interval']), math.min(_trunc(interval), _num(cfg['max_interval'])));
  return card
    ..['state'] = 'review'
    ..['step'] = 0
    ..['interval'] = interval
    ..['due'] = _isoDay(_addDays(today, interval.toInt()));
}

Card _answerLearning(Card card, int rating, DateTime now, DateTime today, SchedulerConfig cfg) {
  final steps = _steps(card['state'] == 'relearning' ? cfg['relearn_steps'] : cfg['learning_steps']);
  if (steps.isEmpty) return _graduate(card, today, cfg, rating == easy);
  var step = math.min(_truthy(card['step']) ? _num(card['step']) : 0, steps.length - 1).toInt();
  num delay;
  if (rating == easy) return _graduate(card, today, cfg, true);
  if (rating == again) {
    step = 0;
    delay = steps[0];
  }
  // SADE MERDIVEN (VocabTV 2026-11-15, arkadas: '1 dk, 5 dk, 10 dk, 4 gun mantiksiz'): Anki'de Zor = iki adimin ortasi (5.5 dk), Iyi = bir sonraki
  // adim (10 dk) idi; dugmelerde 10 dk'dan 4 gune atlayan, anlasilmayan bir sira cikiyordu. Artik her dugme bir basamak:
  // Tekrar = ilk adim (1 dk), Zor = son adim (10 dk, bu oturumda bir kez daha), Iyi = mezun (yarin), Kolay = 4 gun.
  else if (rating == hard) {
    step = steps.length - 1;
    delay = steps[step];
  } else {
    return _graduate(card, today, cfg, false);
  }
  card['step'] = step;
  card['due'] = fmt(_addMinutes(now, delay));
  return card;
}

Card _answerReview(Card card, int rating, DateTime now, DateTime today, SchedulerConfig cfg) {
  final interval = math.max(_num(card['interval']), 1);
  final late = math.max(0, _daysBetween(_dayFromIso(card['due'] as String), today));
  final ease = _num(card['ease']);
  final hardIvl = _constrain(interval * _num(cfg['hard_interval']), interval + 1, cfg);
  num next;
  if (rating == again) {
    card['lapses'] = (_truthy(card['lapses']) ? _num(card['lapses']) : 0) + 1;
    card['ease'] = math.max(minEase, ease + _ease['again']!);
    card['interval'] =
        math.max(_num(cfg['min_interval']), math.min(_trunc(interval * _num(cfg['new_interval'])), _num(cfg['max_interval'])));
    final relearn = _steps(cfg['relearn_steps']);
    if (relearn.isEmpty) {
      card['due'] = _isoDay(_addDays(today, _num(card['interval']).toInt()));
      return card;
    }
    return card
      ..['state'] = 'relearning'
      ..['step'] = 0
      ..['due'] = fmt(_addMinutes(now, relearn[0]));
  }
  if (rating == hard) {
    card['ease'] = math.max(minEase, ease + _ease['hard']!);
    next = hardIvl;
  } else if (rating == good) {
    next = _constrain((interval + (late / 2).floor()) * ease, hardIvl + 1, cfg);
  } else {
    final goodIvl = _constrain((interval + (late / 2).floor()) * ease, hardIvl + 1, cfg);
    next = _constrain((interval + late) * ease * _num(cfg['easy_bonus']), goodIvl + 1, cfg);
    card['ease'] = ease + _ease['easy']!;
  }
  card['interval'] = next;
  card['due'] = _isoDay(_addDays(today, next.toInt()));
  return card;
}

/// Karti cevaplar, YENI kart dondurur (girdi degismez).
Card answer(Card card, int rating, DateTime now, [SchedulerConfig? config]) {
  if (!ratings.contains(rating)) throw ArgumentError('Unknown rating: $rating');
  final cfg = _cfgOf(config);
  final today = studyDay(now);
  final next = <String, dynamic>{
    ...card,
    'reps': (_truthy(card['reps']) ? _num(card['reps']) : 0) + 1,
    'reviews': (_truthy(card['reviews']) ? _num(card['reviews']) : 0) + 1,
    'last_reviewed': fmt(now),
  };
  if (next['state'] == 'review') return _answerReview(next, rating, now, today, cfg);
  if (next['state'] == 'new') {
    next
      ..['state'] = 'learning'
      ..['step'] = 0
      ..['ease'] = cfg['starting_ease']
      ..['interval'] = 0;
  }
  return _answerLearning(next, rating, now, today, cfg);
}

// yarim YUKARI yuvarlama, bilgisayardaki scheduler._half_up / _one_decimal ile AYNI (JS toFixed bazi sayilarda farkli yuvarliyor)
int _halfUp(num x) => (x + 0.5).floor();
final _trailingZeros = RegExp(r'\.?0+$');
String _oneDecimal(num x) => (_halfUp(x * 10) / 10).toStringAsFixed(1).replaceFirst(_trailingZeros, '');

/// Cevaptan sonra ne zaman: '<1m', '10m', '2h', '1d', '3.2mo', '1.4y'.
String describeInterval(Card card, DateTime now) {
  if (card['state'] == 'learning' || card['state'] == 'relearning') {
    final minutes = (parseDt(card['due'] as String).millisecondsSinceEpoch - now.millisecondsSinceEpoch) / 60000;
    if (minutes < 1) return '<1m';
    if (minutes < 60) return '${_halfUp(minutes)}m';
    final hours = minutes / 60;
    return hours < 24 ? '${_oneDecimal(hours)}h' : '${_halfUp(hours / 24)}d';
  }
  final days = math.max(_daysBetween(studyDay(now), _dayFromIso(card['due'] as String)), 0);
  if (days < 31) return '${days}d';
  if (days < 365) return '${_oneDecimal(days / 30)}mo';
  return '${_oneDecimal(days / 365)}y';
}

/// Dort dugmenin altindaki 'sonra ne zaman' yazilari: {1: '1m', 2: '10m', 3: '1d', 4: '4d'}.
Map<int, String> preview(Card card, DateTime now, [SchedulerConfig? config]) =>
    {for (final r in ratings) r: describeInterval(answer(card, r, now, config), now)};

/// BILINENE KAC ADIM: kart kac kez daha 'Iyi' denirse 'bilinen' sayilir (aralik >= matureDays). Her cevap vadesi geldiginde
/// verilmis kabul edilir. Yeni kart: 5.
int goodsToMature(Card card, DateTime now, {SchedulerConfig? config, int matureDays = 21}) {
  var c = card;
  var at = now;
  var n = 0;
  while (!(c['state'] == 'review' && (_truthy(c['interval']) ? _num(c['interval']) : 0) >= matureDays) && n < 12) {
    c = answer(c, good, at, config);
    n += 1;
    final due = parseDt(c['due'] as String);
    at = DateTime.fromMillisecondsSinceEpoch(math.max(at.millisecondsSinceEpoch, due.millisecondsSinceEpoch) + 12 * 3600000);
  }
  return n;
}
