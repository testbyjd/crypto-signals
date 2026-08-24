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

class CompactFinancialDisclaimerNotice extends StatelessWidget {
  const CompactFinancialDisclaimerNotice({
    super.key,
    required this.disclaimer,
  });

  final String disclaimer;

  Future<void> _showFullDisclaimer(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
          child: FinancialDisclaimerNotice(disclaimer: disclaimer),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Final placement and wording remain subject to legal review. This compact
    // primary-screen notice must never displace the latest setup or key levels.
    return Semantics(
      button: true,
      label:
          'Informational only. Not financial advice. Open full disclaimer.',
      child: InkWell(
        onTap: () => _showFullDisclaimer(context),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          constraints: const BoxConstraints(minHeight: AppLayout.minTapTarget),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: AppColors.caution.withValues(alpha: 0.07),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: AppColors.caution.withValues(alpha: 0.32),
            ),
          ),
          child: const Row(
            children: [
              Icon(
                Icons.info_outline_rounded,
                color: AppColors.caution,
                size: 17,
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Informational only · Not financial advice',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textMuted,
                size: 19,
              ),
            ],
          ),
        ),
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

class ApiCompactFinancialDisclaimerNotice extends ConsumerWidget {
  const ApiCompactFinancialDisclaimerNotice({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final legalAsync = ref.watch(legalContentProvider);

    return legalAsync.when(
      data: (legal) => CompactFinancialDisclaimerNotice(
        disclaimer: legal.financialDisclaimer,
      ),
      loading: () => const CompactFinancialDisclaimerNotice(disclaimer: ''),
      error: (_, __) => const CompactFinancialDisclaimerNotice(disclaimer: ''),
    );
  }
}
