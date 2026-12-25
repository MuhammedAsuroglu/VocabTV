import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../models/class_model_utils.dart';

// Sinif/odev ekranlarinin ortak kucuk parcalari (ogretmen ve ogrenci tarafi).

/// Yuzde cubugu + sayi. Genislik sabit: dar ekranda satirin geri kalani (baslik) kirilarak sigar.
class PercentBar extends StatelessWidget {
  const PercentBar({super.key, required this.percent, this.late = false, this.width = 72});

  final int percent;
  final bool late;
  final double width;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = late ? scheme.error : (percent >= 100 ? cefrColors['A1']! : AppColors.night);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: width,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: (percent.clamp(0, 100)) / 100,
              minHeight: 8,
              color: Theme.of(context).brightness == Brightness.dark && !late && percent < 100
                  ? AppColors.subtitle
                  : color,
              backgroundColor: scheme.onSurface.withValues(alpha: 0.12),
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 44,
          child: Text(
            '%$percent',
            textAlign: TextAlign.end,
            style: TextStyle(color: late ? scheme.error : null),
          ),
        ),
      ],
    );
  }
}

/// 'Son tarih: 01.02.2027' ve gectiyse 'Gecikti' etiketi.
class DueLabel extends StatelessWidget {
  const DueLabel({super.key, required this.dueAt, this.late = false, this.prefix});

  final DateTime? dueAt;
  final bool late;
  final String? prefix;

  @override
  Widget build(BuildContext context) {
    final error = Theme.of(context).colorScheme.error;
    final due = dueAt == null ? 'Son tarih yok' : 'Son tarih: ${formatDay(dueAt!)}';
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(prefix == null || prefix!.isEmpty ? due : '$prefix · $due'),
        if (late)
          Text(
            'Gecikti',
            style: TextStyle(color: error, fontWeight: FontWeight.w600),
          ),
      ],
    );
  }
}

/// Bolum basligi (ana sayfa ve rapordaki gruplar).
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 16, bottom: 8),
    child: Text(text, style: Theme.of(context).textTheme.titleMedium),
  );
}

/// Liste icinde bos durum (sayfanin tamami degil, bir bolumu bossa).
class InlineEmpty extends StatelessWidget {
  const InlineEmpty({super.key, required this.message, this.actionLabel, this.onAction});
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(message),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 12),
            FilledButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    ),
  );
}
