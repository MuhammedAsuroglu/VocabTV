import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/observer_link.dart';
import '../../models/observer_progress.dart';
import '../../providers/auth_provider.dart';
import '../../repositories/observer_link_repository.dart';
import '../../repositories/observer_progress_repository.dart';
import '../../services/app_services.dart';
import '../../widgets/page_body.dart';
import '../../widgets/state_views.dart';

/// Ogrenci ilerlemesi, SALT OKUNUR: bu ekranda hicbir yazma dugmesi bulunmaz (FR-51).
class ObserverStudentScreen extends StatefulWidget {
  const ObserverStudentScreen({super.key, required this.studentId});
  final String studentId;

  @override
  State<ObserverStudentScreen> createState() => _ObserverStudentScreenState();
}

class _ObserverStudentScreenState extends State<ObserverStudentScreen> {
  late Future<({ObserverLink? link, ObserverProgress? progress})> _future = _load();

  Future<({ObserverLink? link, ObserverProgress? progress})> _load() async {
    final db = context.read<AppServices>().db;
    final uid = context.read<AuthProvider>().user!.uid;
    // Once baglanti: yoksa ogrenci verisi zaten kuralda reddedilir, anlasilir mesaj gosterilir.
    final link = await ObserverLinkRepository(db).findLink(uid, widget.studentId);
    if (link == null) return (link: null, progress: null);
    return (link: link, progress: await ObserverProgressRepository(db).load(widget.studentId));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Öğrenci ilerlemesi')),
      body: FutureBuilder(
        future: _future,
        builder: (context, snap) => AsyncBody<({ObserverLink? link, ObserverProgress? progress})>(
          snapshot: snap,
          onRetry: () => setState(() => _future = _load()),
          isEmpty: (d) => d.link == null,
          emptyMessage: 'Bu öğrenciye bağlı değilsin.',
          emptyIcon: Icons.link_off,
          builder: (context, d) => _ProgressView(name: d.link!.studentName, progress: d.progress!),
        ),
      ),
    );
  }
}

class _ProgressView extends StatelessWidget {
  const _ProgressView({required this.name, required this.progress});
  final String name;
  final ObserverProgress progress;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final top = progress.days.fold(1, (m, d) => math.max(m, d.reviews));
    return PageBody(
      scrollable: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(name, style: text.headlineSmall),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _Stat(label: 'Bilinen kelime', value: progress.knownCount)),
              const SizedBox(width: 8),
              Expanded(child: _Stat(label: 'Kayıtlı kelime', value: progress.savedCount)),
            ],
          ),
          const SizedBox(height: 16),
          Text('Son 7 gün', style: text.titleMedium),
          if (progress.isEmpty)
            const Padding(padding: EdgeInsets.only(top: 8), child: Text('Henüz çalışma kaydı yok.')),
          for (final d in progress.days.reversed)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('${d.date.substring(8)}.${d.date.substring(5, 7)}', style: text.titleSmall),
                    const SizedBox(height: 4),
                    Text('${d.reviews} tekrar · ${d.correct} doğru · ${d.newWords} yeni kelime'),
                    const SizedBox(height: 6),
                    LinearProgressIndicator(value: d.reviews / top),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Text('$value', style: Theme.of(context).textTheme.headlineSmall),
            Text(label, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
