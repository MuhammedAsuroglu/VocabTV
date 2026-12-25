import 'dart:math' show max;

import 'package:flutter/foundation.dart';

import '../core/srs/scheduler.dart' as srs;
import '../core/srs/spec.dart' show studyDefaults;
import '../models/word_card.dart';
import '../repositories/word_repository.dart';

/// Tekrar ekraninin durumu: sira, kart cevrildi mi, cevap yazimi, oturum ozeti.
/// Sira: vakti gelen ogrenme kartlari (en eskisi once), sonra tekrar kartlari, sonra yeni kartlar (gunde en fazla
/// new_per_day; VocabTV study_defaults). Bilinen kelimenin karti askidadir, siraya girmez (word_state kurali).
/// Cevaptan sonra kart hala ogrenme adimindaysa ve learnAhead (20 dk) icinde vakti geliyorsa oturum sonuna eklenir:
/// 'Tekrar' denen kart ayni oturumda yeniden sorulsun.
class ReviewSession extends ChangeNotifier {
  ReviewSession(this._repo, {DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  final WordRepository _repo;
  final DateTime Function() _clock;

  final List<SavedWord> _queue = [];
  bool _started = false;
  bool _flipped = false;
  bool _busy = false;
  Object? _error;
  int _reviewed = 0;
  int _correct = 0;

  bool get started => _started;
  bool get flipped => _flipped;
  bool get busy => _busy;

  /// Son cevap yazilamadiysa hata (ekran mesaj gosterir; kart yerinde kalir, tekrar denenebilir).
  Object? get error => _error;
  int get reviewed => _reviewed;
  int get correct => _correct;
  int get remaining => _queue.length;
  bool get done => _started && _queue.isEmpty;
  SavedWord? get current => _queue.isEmpty ? null : _queue.first;

  /// Siradaki kartin dort dugmesinin altindaki aralik ('10m', '1d').
  Map<int, String> get previews => current == null ? const {} : srs.preview(current!.toCard(), _clock());

  /// Bugun tekrar edilecek kartlar (ana sayfadaki sayi da bunu kullanir).
  static List<SavedWord> dueCards(List<SavedWord> saved, Set<String> known, DateTime now, {int? newLimit}) {
    final today = srs.studyDayIso(now);
    final startedToday = saved.where((w) => w.startedOn == today).length;
    final limit = max(0, (newLimit ?? studyDefaults['new_per_day']!) - startedToday);
    final learning = <SavedWord>[], review = <SavedWord>[], fresh = <SavedWord>[];
    for (final w in saved) {
      if (known.contains(w.lemma)) continue;
      if (w.state == 'new') {
        fresh.add(w);
        continue;
      }
      if (w.due == null) continue;
      bool available;
      try {
        available = srs.isAvailable(w.toCard(), now);
      } on FormatException {
        available = false; // bozuk tarih metni: kart atlanir, oturum bozulmaz
      }
      if (!available) continue;
      (w.state == 'review' ? review : learning).add(w);
    }
    int byDue(SavedWord a, SavedWord b) => (a.due ?? '').compareTo(b.due ?? '');
    learning.sort(byDue);
    review.sort(byDue);
    final createdFar = DateTime(9999);
    fresh.sort((a, b) => (a.createdAt ?? createdFar).compareTo(b.createdAt ?? createdFar));
    return [...learning, ...review, ...fresh.take(limit)];
  }

  void start(List<SavedWord> saved, Set<String> known) {
    _queue
      ..clear()
      ..addAll(dueCards(saved, known, _clock()));
    _started = true;
    _flipped = false;
    _reviewed = 0;
    _correct = 0;
    _error = null;
    notifyListeners();
  }

  /// Sekmeye donuste (sekme durumu bellekte kalir): yarim oturum surer ama silinen / bilinen kartlar cikar;
  /// oturum bitmis ya da bossa bastan kurulur ki yeni kaydedilen kelimeler gelsin.
  void resume(List<SavedWord> saved, Set<String> known) {
    if (_busy) return;
    if (!_started || _queue.isEmpty) return start(saved, known);
    final alive = {for (final w in saved) if (!known.contains(w.lemma)) w.lemma};
    final head = current?.lemma;
    _queue.removeWhere((w) => !alive.contains(w.lemma));
    if (_queue.isEmpty) return start(saved, known);
    if (current?.lemma != head) _flipped = false;
    notifyListeners();
  }

  void flip() {
    if (current == null || _flipped) return;
    _flipped = true;
    notifyListeners();
  }

  Future<void> answer(int rating) async {
    final card = current;
    if (card == null || _busy) return; // cift dokunma ikinci cevabi yazmasin
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      final now = _clock();
      final next = await _repo.answer(card, rating, now: now);
      _queue.removeAt(0);
      _reviewed++;
      if (rating != srs.again) _correct++;
      if (_comesBackSoon(next, now)) _queue.add(next);
      _flipped = false;
    } catch (e) {
      _error = e;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  bool _comesBackSoon(SavedWord w, DateTime now) {
    if (w.state != 'learning' && w.state != 'relearning') return false;
    final due = w.due;
    if (due == null) return false;
    return !srs.parseDt(due).isAfter(now.add(const Duration(minutes: srs.learnAheadMinutes)));
  }
}
