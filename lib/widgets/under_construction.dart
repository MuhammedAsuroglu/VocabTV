import 'package:flutter/material.dart';

import 'state_views.dart';

/// Modul ekrani yazilana kadar rotanin yer tutucusu. Rota ve rol korumasi simdiden calisir; modul ajani
/// kendi routes_*.dart dosyasinda builder'i gercek ekranla degistirir.
/// fullPage: true -> kabugun disinda acilan sayfa (kendi AppBar'i ve geri tusu var).
class UnderConstruction extends StatelessWidget {
  const UnderConstruction({super.key, required this.title, this.fullPage = false});

  final String title;
  final bool fullPage;

  static const label = 'Yapım aşamasında';

  @override
  Widget build(BuildContext context) {
    final body = EmptyView(message: fullPage ? label : '$title\n$label', icon: Icons.construction_outlined);
    if (!fullPage) return body;
    return Scaffold(appBar: AppBar(title: Text(title)), body: body);
  }
}
