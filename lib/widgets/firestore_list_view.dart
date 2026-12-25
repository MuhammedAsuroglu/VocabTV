import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme.dart';
import 'state_views.dart';

/// Repository'den gelen canli listeyi (`Stream<List<T>>`) yukleniyor / hata / bos / liste durumlarindan biriyle
/// cizer (AsyncBody). Liste ekranlarinin cogu bununla yazilir; durumlari ekran tek tek kurmaz.
///
/// [stream] bir FABRIKA: akis initState'te ve 'Tekrar dene'de yeniden olusturulur. Hata veren Firestore akisi
/// kapanir, ayni akisa yeniden abone olunamaz. Her build'de yeni akis kurulmasin diye fabrika degisince
/// akis yenilenmez; sorgu parametresi degisirse (orn. secilen sinif) widget'a yeni bir Key ver.
///
/// Genislik: icerik en fazla 560 px (wide: true ise kMaxWideContentWidth) ortalanir ama kaydirma tum ekranda.
class FirestoreListView<T> extends StatefulWidget {
  const FirestoreListView({
    super.key,
    required this.stream,
    required this.itemBuilder,
    this.filter,
    this.header,
    this.emptyMessage = 'Burada henüz bir şey yok.',
    this.emptyIcon = Icons.inbox_outlined,
    this.emptyActionLabel,
    this.onEmptyAction,
    this.filteredEmptyMessage = 'Aramana uyan kayıt yok.',
    this.wide = false,
    this.separator = const SizedBox(height: 8),
  });

  final Stream<List<T>> Function() stream;
  final Widget Function(BuildContext context, T item) itemBuilder;

  /// Istemci tarafi suzgec (arama kutusu). Firestore'a yeni sorgu gondermeden listeyi daraltir.
  final bool Function(T item)? filter;

  /// Listenin ustunde sabit duran parca (arama kutusu, suzgec cipleri). Bos durumda da gorunur:
  /// arama sonucu bossa kutu kaybolmasin.
  final Widget? header;

  final String emptyMessage;
  final IconData emptyIcon;
  final String? emptyActionLabel;
  final VoidCallback? onEmptyAction;

  /// Veri var ama suzgec hepsini eledi.
  final String filteredEmptyMessage;
  final bool wide;
  final Widget separator;

  @override
  State<FirestoreListView<T>> createState() => _FirestoreListViewState<T>();
}

class _FirestoreListViewState<T> extends State<FirestoreListView<T>> {
  late Stream<List<T>> _stream = widget.stream();

  void _retry() => setState(() => _stream = widget.stream());

  @override
  Widget build(BuildContext context) {
    final maxWidth = widget.wide ? kMaxWideContentWidth : kMaxContentWidth;
    return LayoutBuilder(builder: (context, box) {
      // Kenar boslugu, icerigi ortalayacak kadar; kaydirma cubugu yine ekranin kenarinda kalir.
      final side = math.max(16.0, (box.maxWidth - maxWidth) / 2);
      final list = StreamBuilder<List<T>>(
        stream: _stream,
        builder: (context, snap) => AsyncBody<List<T>>(
          snapshot: snap,
          onRetry: _retry,
          isEmpty: (items) => items.isEmpty,
          emptyMessage: widget.emptyMessage,
          emptyIcon: widget.emptyIcon,
          emptyActionLabel: widget.emptyActionLabel,
          onEmptyAction: widget.onEmptyAction,
          builder: (context, items) {
            final shown = widget.filter == null ? items : items.where(widget.filter!).toList();
            if (shown.isEmpty) return EmptyView(message: widget.filteredEmptyMessage, icon: Icons.search_off);
            return ListView.separated(
              padding: EdgeInsets.fromLTRB(side, 12, side, 24),
              itemCount: shown.length,
              separatorBuilder: (_, _) => widget.separator,
              itemBuilder: (context, i) => widget.itemBuilder(context, shown[i]),
            );
          },
        ),
      );
      if (widget.header == null) return list;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(padding: EdgeInsets.fromLTRB(side, 12, side, 0), child: widget.header),
          Expanded(child: list),
        ],
      );
    });
  }
}

