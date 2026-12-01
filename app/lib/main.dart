import 'package:flutter/material.dart';

void main() {
  runApp(const PhoebixApp());
}

/// Placeholder shell until the UI milestone (M3); the domain, data and services layers come first.
class PhoebixApp extends StatelessWidget {
  const PhoebixApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Phoebix',
      theme: ThemeData(colorSchemeSeed: const Color(0xFF287B68), useMaterial3: true),
      home: const Scaffold(body: Center(child: Text('Phoebix'))),
    );
  }
}
