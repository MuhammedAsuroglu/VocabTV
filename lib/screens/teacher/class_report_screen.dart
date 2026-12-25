import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/class_report.dart';
import '../../providers/auth_provider.dart';
import '../../repositories/assignment_repository.dart';
import '../../services/app_services.dart';
import '../../widgets/firestore_list_view.dart';
import '../classes/class_widgets.dart';

/// Ekran 19: Sinif raporu. Her ogrenci icin kart: ortalama, geciken sayisi, odev basina yuzde.
/// Tablo yerine kart: 360 px'te ogrenci x odev tablosu yana tasiyordu; kartta odev adi kirilarak sigar.
/// Veri yalnizca class_members + assignment_progress (ogrencinin kisisel kelimeleri okunmaz).
class ClassReportScreen extends StatelessWidget {
  const ClassReportScreen({super.key, required this.classId});
  final String classId;

  @override
  Widget build(BuildContext context) {
    final repo = AssignmentRepository(context.read<AppServices>().db);
    final uid = context.read<AuthProvider>().user?.uid ?? '';
    return Scaffold(
      appBar: AppBar(title: const Text('Sınıf raporu')),
      // Rapor tek bir akis; FirestoreListView liste bekledigi icin rapor satirlara (ogrenci) cevrilir.
      body: FirestoreListView<_Row>(
        stream: () => repo.watchClassReport(classId: classId, teacherId: uid).map(_rows),
        emptyMessage: 'Sınıfta henüz öğrenci yok. Rapor, öğrenciler katılıp ödev yaptıkça dolar.',
        emptyIcon: Icons.bar_chart,
        wide: true,
        itemBuilder: (context, row) => row.header ? _Summary(report: row.report) : _StudentCard(row: row),
      ),
    );
  }

  static List<_Row> _rows(ClassReport r) {
    if (r.members.isEmpty) return const [];
    return [_Row(r, null), for (final m in r.members) _Row(r, m.studentId)];
  }
}

class _Row {
  const _Row(this.report, this.studentId);
  final ClassReport report;
  final String? studentId;
  bool get header => studentId == null;
}

class _Summary extends StatelessWidget {
  const _Summary({required this.report});
  final ClassReport report;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final late = report.members.where((m) => report.lateCount(m.studentId, now) > 0).length;
    return Text(
      '${report.members.length} öğrenci · ${report.assignments.length} ödev'
      '${late > 0 ? ' · $late öğrencinin gecikmiş ödevi var' : ''}',
      style: Theme.of(context).textTheme.titleMedium,
    );
  }
}

class _StudentCard extends StatelessWidget {
  const _StudentCard({required this.row});
  final _Row row;

  @override
  Widget build(BuildContext context) {
    final r = row.report;
    final sid = row.studentId!;
    final member = r.members.firstWhere((m) => m.studentId == sid);
    final now = DateTime.now();
    final lateCount = r.lateCount(sid, now);
    final error = Theme.of(context).colorScheme.error;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    member.studentName.isEmpty ? 'Adsız öğrenci' : member.studentName,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (r.assignments.isNotEmpty) PercentBar(percent: r.averageFor(sid)),
              ],
            ),
            if (lateCount > 0)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  '$lateCount gecikmiş ödev',
                  style: TextStyle(color: error, fontWeight: FontWeight.w600),
                ),
              ),
            if (r.assignments.isEmpty)
              const Padding(padding: EdgeInsets.only(top: 8), child: Text('Bu sınıfa henüz ödev verilmedi.')),
            for (final a in r.assignments) ...[
              const Divider(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(a.title),
                        DueLabel(dueAt: a.dueAt, late: r.isLate(a, sid, now)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  PercentBar(percent: r.percentFor(a.id, sid), late: r.isLate(a, sid, now), width: 56),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
