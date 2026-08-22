import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/widgets/common_widgets.dart';

class LegalDocumentScreen extends StatelessWidget {
  const LegalDocumentScreen({
    super.key,
    required this.title,
    required this.url,
    this.summary,
  });

  final String title;
  final String url;
  final String? summary;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AppCard(
            semanticLabel: '$title document, $url',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 12),
                Text(
                  summary ??
                      'This document is published at the public URL below. '
                      'Open it in your browser to read the current version.',
                ),
                const SizedBox(height: 12),
                SelectableText(url),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: url.isEmpty ? null : () => _openUrl(context, url),
                  icon: const Icon(Icons.open_in_browser),
                  label: const Text('Open public URL'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openUrl(BuildContext context, String rawUrl) async {
    final uri = Uri.tryParse(rawUrl);
    if (uri == null || !(uri.isScheme('https') || uri.isScheme('http'))) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Legal URL is not configured yet.')),
        );
      }
      return;
    }

    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open $rawUrl')),
      );
    }
  }
}
