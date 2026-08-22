import 'package:flutter/material.dart';

void main() {
  runApp(const CryptoSignalsApp());
}

class CryptoSignalsApp extends StatelessWidget {
  const CryptoSignalsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Crypto Signals - Impax24',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2F6FED),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const PlaceholderHomeScreen(),
    );
  }
}

class PlaceholderHomeScreen extends StatelessWidget {
  const PlaceholderHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Crypto Signals - Impax24'),
      ),
      body: const Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Stage 0 bootstrap',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
            ),
            SizedBox(height: 12),
            Text(
              'Transparent crypto trade setups and market alerts. '
              'Informational only — no trade execution.',
            ),
            SizedBox(height: 24),
            Text('Package: com.cryptosignals'),
            Text('Target SDK: 36'),
            Text('Min SDK: 26'),
          ],
        ),
      ),
    );
  }
}
