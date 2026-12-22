import 'package:flutter/material.dart';

import 'core/theme.dart';
import 'widgets/state_views.dart';

void main() {
  runApp(const VocabTvApp());
}

class VocabTvApp extends StatelessWidget {
  const VocabTvApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'VocabTV',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      home: const Scaffold(body: LoadingView()),
    );
  }
}
