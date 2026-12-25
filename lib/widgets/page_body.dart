import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Her ekranin govde cercevesi (docs/05 duyarlilik): icerik en fazla 560 px genislikte ortalanir, tablette
/// satirlar ekrana yayilip okunmaz hale gelmez. Liste/izgara gibi genis icerik icin wide: true (en fazla
/// kMaxWideContentWidth). Ekranlar kendi ConstrainedBox'ini kurmaz: genislik kurali tek yerde kalsin.
class PageBody extends StatelessWidget {
  const PageBody({
    super.key,
    required this.child,
    this.wide = false,
    this.scrollable = false,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final bool wide;

  /// true ise icerik SingleChildScrollView icinde: form ekranlarinda klavye acilinca tasma olmasin.
  /// Kendi kaydirmasi olan cocuk (ListView) icin false birakilir.
  final bool scrollable;
  final EdgeInsetsGeometry padding;

  double get maxWidth => wide ? kMaxWideContentWidth : kMaxContentWidth;

  @override
  Widget build(BuildContext context) {
    final body = Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(padding: padding, child: child),
      ),
    );
    // Kaydirma tum genislikte: kenar bosluguna dokunarak da kaydirilabilsin.
    return scrollable ? SingleChildScrollView(child: body) : body;
  }
}
