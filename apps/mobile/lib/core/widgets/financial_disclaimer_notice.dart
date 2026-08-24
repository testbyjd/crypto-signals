import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/repository_providers.dart';
import '../theme/app_theme.dart';
import 'common_widgets.dart';

class FinancialDisclaimerNotice extends StatelessWidget {
  const FinancialDisclaimerNotice({
    super.key,
    required this.disclaimer,
  });

  final String disclaimer;

  @override
  Widget build(BuildContext context) {
    final available = disclaimer.trim().isNotEmpty;

    return AppCard(
      semanticLabel: available
          ? 'Important financial disclaimer. $disclaimer'
          : 'Important financial disclaimer is unavailable',
      borderColor: AppColors.caution.withValues(alpha: 0.5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.gavel_outlined,
                color: AppColors.caution,
                size: 21,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  'IMPORTANT · NO PERSONALISED INVESTMENT ADVICE',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppColors.caution,
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SelectableText(
            available
                ? disclaimer
                : 'The required financial disclaimer could not be loaded. Connect and retry before relying on published setup information.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}

class ApiFinancialDisclaimerNotice extends ConsumerWidget {
  const ApiFinancialDisclaimerNotice({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final legalAsync = ref.watch(legalContentProvider);

    return legalAsync.when(
      data: (legal) => FinancialDisclaimerNotice(
        disclaimer: legal.financialDisclaimer,
      ),
      loading: () => AppCard(
        semanticLabel: 'Loading the required financial disclaimer',
        borderColor: AppColors.caution.withValues(alpha: 0.5),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('IMPORTANT · NO PERSONALISED INVESTMENT ADVICE'),
            SizedBox(height: 12),
            LinearProgressIndicator(),
          ],
        ),
      ),
      error: (_, __) => const FinancialDisclaimerNotice(disclaimer: ''),
    );
  }
}
