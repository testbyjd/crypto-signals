import 'package:flutter/material.dart';

import '../../core/widgets/common_widgets.dart';

class LegalDocumentScreen extends StatelessWidget {
  const LegalDocumentScreen({
    super.key,
    required this.title,
    required this.url,
  });

  final String title;
  final String url;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Placeholder legal document',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                Text(
                  'Stage 1 uses a local placeholder. Production will load the approved document from:',
                ),
                const SizedBox(height: 8),
                SelectableText(url),
                const SizedBox(height: 16),
                const Text(
                  'Crypto markets involve substantial risk. Signals are informational only and do not '
                  'constitute financial advice. Past performance does not guarantee future results.',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
