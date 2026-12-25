import 'package:flutter/foundation.dart';

import '../models/invite_code.dart';
import '../repositories/invite_code_repository.dart';
import '../services/error_messages.dart';

/// Sinifa katil ekraninin (13) durumu: kod yaz -> onizle (sinif adi) -> katil.
/// Iki adim: ogrenci yanlis sinifa katilmadan once kodun hangi sinifa ait oldugunu gorsun (modules/sinif-ve-odev.md).
class JoinClassProvider extends ChangeNotifier {
  JoinClassProvider(this._repo, {required this.studentId, required this.studentName});

  final InviteCodeRepository _repo;
  final String studentId;
  final String studentName;

  bool _busy = false;
  String? _error;
  InviteCode? _preview;
  bool _joined = false;
  bool _disposed = false;

  bool get busy => _busy;
  String? get error => _error;

  /// Kod gecerliyse onizleme (label = sinif adi).
  InviteCode? get preview => _preview;
  bool get joined => _joined;

  Future<void> lookup(String input) async {
    await _run(() async {
      _preview = null;
      _preview = await _repo.lookupClassCode(input);
    });
  }

  Future<void> join() async {
    final p = _preview;
    if (p == null) return;
    await _run(() async {
      await _repo.joinClass(code: p.code, studentId: studentId, studentName: studentName);
      _joined = true;
    });
  }

  /// Onizlemeden vazgecip baska kod yazmak.
  void reset() {
    _preview = null;
    _error = null;
    _joined = false;
    _notify();
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    _busy = true;
    _error = null;
    _notify();
    try {
      await action();
    } on JoinFailure catch (e) {
      _error = e.message;
    } catch (e) {
      _error = userMessageFor(e);
    } finally {
      _busy = false;
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
