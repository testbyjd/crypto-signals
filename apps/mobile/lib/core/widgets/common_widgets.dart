import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/enums.dart';
import '../../data/models/models.dart';
import '../theme/app_theme.dart';

class CenteredContent extends StatelessWidget {
  const CenteredContent({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppLayout.maxContentWidth),
        child: child,
      ),
    );
  }
}

class AppSettingsAction extends StatelessWidget {
  const AppSettingsAction({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: () => context.push('/settings'),
      tooltip: 'Settings',
      icon: const Icon(Icons.settings_outlined),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.action,
  });

  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontSize: 23),
            ),
          ),
          if (action != null) action!,
        ],
      ),
    );
  }
}

class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    required this.semanticLabel,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
    this.gradient,
    this.borderColor,
  });

  final Widget child;
  final VoidCallback? onTap;
  final String semanticLabel;
  final EdgeInsets padding;
  final Gradient? gradient;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final card = Container(
      decoration: BoxDecoration(
        color: gradient == null ? AppColors.surface : null,
        gradient: gradient,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor ?? AppColors.border),
        boxShadow: const [
          BoxShadow(color: Color(0x33000000), blurRadius: 20, offset: Offset(0, 10)),
        ],
      ),
      child: Padding(padding: padding, child: child),
    );

    // A card that is not tappable still needs its label: screen readers
    // otherwise get nothing but the loose text fragments inside it. Binding the
    // label to onTap silently dropped it wherever a card was display-only.
    if (onTap == null) {
      return Semantics(label: semanticLabel, container: true, child: card);
    }

    return Semantics(
      button: true,
      label: semanticLabel,
      container: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: card,
      ),
    );
  }
}

class BrandLockup extends StatelessWidget {
  const BrandLockup({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final size = compact ? 34.0 : 42.0;
    // The wordmark is a logotype, not body copy. Letting it scale to 2x blew
    // the app bar apart; the accessible text is the semantics label above it.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.15,
      child: Semantics(
      label: 'Impax24, Crypto Signals and Market Intelligence',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            compact
                ? 'assets/brand/impax24_mark_small.png'
                : 'assets/brand/impax24_mark.png',
            width: size,
            height: size,
            filterQuality: FilterQuality.high,
          ),
          const SizedBox(width: 10),
          // The tagline is wider than the mark, so the lockup has to be able to
          // give way when it shares a row with actions on a narrow screen.
          Flexible(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'IMPAX24',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontSize: compact ? 25 : 29,
                        height: 0.9,
                        letterSpacing: 1.5,
                      ),
                ),
                if (!compact)
                  const Text(
                    'CRYPTO SIGNALS · MARKET INTELLIGENCE',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 7.4,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.72,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      ),
    );
  }
}

class CoinAvatar extends StatelessWidget {
  const CoinAvatar({super.key, required this.symbol, this.size = 42});

  final String symbol;
  final double size;

  @override
  Widget build(BuildContext context) {
    final base = symbol.replaceAll('USDT', '').replaceAll('/', '');
    final assetPath = switch (base.toUpperCase()) {
      'BTC' => 'assets/coins/btc.png',
      'ETH' => 'assets/coins/eth.png',
      'SOL' => 'assets/coins/sol.png',
      'LINK' => 'assets/coins/link.png',
      'AVAX' => 'assets/coins/avax.png',
      _ => null,
    };
    return Semantics(
      label: '$base coin',
      child: ExcludeSemantics(
        child: Container(
          width: size,
          height: size,
          clipBehavior: Clip.antiAlias,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: assetPath == null ? AppGradients.brand : null,
            border: Border.all(
              color: AppColors.textPrimary.withValues(alpha: 0.16),
            ),
          ),
          child: assetPath == null
              ? Text(
                  base.isEmpty
                      ? '?'
                      : base.substring(0, base.length < 2 ? base.length : 2),
                  style: TextStyle(
                    color: AppColors.background,
                    fontSize: size * 0.31,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.5,
                  ),
                )
              : Image.asset(
                  assetPath,
                  width: size,
                  height: size,
                  fit: BoxFit.cover,
                  filterQuality: FilterQuality.high,
                ),
        ),
      ),
    );
  }
}

class LabelValue extends StatelessWidget {
  const LabelValue({
    super.key,
    required this.label,
    required this.value,
    this.valueColor,
    this.icon,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$label $value',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 13, color: AppColors.textMuted),
                const SizedBox(width: 5),
              ],
              Flexible(
                child: Text(
                  label.toUpperCase(),
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            value,
            style: TextStyle(
              color: valueColor ?? AppColors.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    required this.icon,
    this.tone = BadgeTone.neutral,
  });

  final String label;
  final IconData icon;
  final BadgeTone tone;

  @override
  Widget build(BuildContext context) {
    final color = switch (tone) {
      BadgeTone.positive => AppColors.positive,
      BadgeTone.negative => AppColors.negative,
      BadgeTone.caution => AppColors.caution,
      BadgeTone.neutral => AppColors.textSecondary,
      BadgeTone.brand => AppColors.brandPrimary,
      BadgeTone.magenta => AppColors.brandMagentaBright,
    };

    return Semantics(
      label: label,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum BadgeTone { positive, negative, caution, neutral, brand, magenta }

class FreshnessBadge extends StatelessWidget {
  const FreshnessBadge({
    super.key,
    required this.health,
    this.developmentData = false,
  });

  final ServiceHealth health;
  final bool developmentData;

  @override
  Widget build(BuildContext context) {
    final icon = switch (health) {
      ServiceHealth.healthy => Icons.circle,
      ServiceHealth.delayed => Icons.schedule_rounded,
      ServiceHealth.stale => Icons.timer_off_outlined,
      ServiceHealth.offline => Icons.cloud_off_outlined,
    };
    final tone = switch (health) {
      ServiceHealth.healthy => BadgeTone.positive,
      ServiceHealth.delayed || ServiceHealth.stale => BadgeTone.caution,
      ServiceHealth.offline => BadgeTone.neutral,
    };
    return StatusBadge(
      label: developmentData && health == ServiceHealth.healthy
          ? 'DEV · LIVE'
          : health.label.toUpperCase(),
      icon: icon,
      tone: tone,
    );
  }
}

class DevelopmentDataIndicator extends StatelessWidget {
  const DevelopmentDataIndicator({super.key, required this.state});

  final MarketDataState state;

  @override
  Widget build(BuildContext context) {
    final freshness = state.freshness.label.toUpperCase();
    return Semantics(
      container: true,
      label:
          'Development data. Provider ${state.provider}. Freshness $freshness.',
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        color: AppColors.caution.withValues(alpha: 0.16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.science_outlined,
              size: 16,
              color: AppColors.caution,
            ),
            const SizedBox(width: 7),
            Flexible(
              child: Text(
                'DEVELOPMENT DATA · $freshness · ${state.provider}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.caution,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.65,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class MetricRow extends StatelessWidget {
  const MetricRow({
    super.key,
    required this.label,
    required this.value,
    this.semanticLabel,
  });

  final String label;
  final String value;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel ?? '$label $value',
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
          ),
          const SizedBox(width: 12),
          Text(
            value,
            style: Theme.of(context).textTheme.labelLarge,
            textAlign: TextAlign.end,
          ),
        ],
      ),
    );
  }
}

class EmptyStateView extends StatelessWidget {
  const EmptyStateView({
    super.key,
    required this.title,
    required this.message,
    this.icon = Icons.inbox_outlined,
  });

  final String title;
  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 48, color: AppColors.textMuted),
          const SizedBox(height: 16),
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(
            message,
            style: Theme.of(context).textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class LoadingSkeleton extends StatelessWidget {
  const LoadingSkeleton({super.key, this.lines = 3});

  final int lines;

  @override
  Widget build(BuildContext context) {
    // Fixed-height placeholder blocks can exceed a short viewport, and a
    // loading state must never be the thing that overflows. Scrolling keeps it
    // safe on small screens without changing how it looks.
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: List.generate(lines, (index) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Container(
              height: index == 0 ? 24 : 56,
              decoration: BoxDecoration(
                color: AppColors.surfaceElevated,
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class ErrorStateView extends StatelessWidget {
  const ErrorStateView({
    super.key,
    required this.message,
    this.onRetry,
  });

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, size: 48, color: AppColors.negative),
          const SizedBox(height: 16),
          Text('Something went wrong', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(message, textAlign: TextAlign.center),
          if (onRetry != null) ...[
            const SizedBox(height: 16),
            FilledButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ],
      ),
    );
  }
}

class ServiceStatusBanner extends StatelessWidget {
  const ServiceStatusBanner({
    super.key,
    required this.health,
    required this.message,
  });

  final ServiceHealth health;
  final String message;

  @override
  Widget build(BuildContext context) {
    final color = switch (health) {
      ServiceHealth.offline => AppColors.caution,
      ServiceHealth.delayed => AppColors.caution,
      ServiceHealth.stale => AppColors.caution,
      ServiceHealth.healthy => AppColors.positive,
    };

    return Semantics(
      label: 'Service status: $message',
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        color: color.withValues(alpha: 0.12),
        child: Row(
          children: [
            Icon(
              switch (health) {
                ServiceHealth.offline => Icons.cloud_off_outlined,
                ServiceHealth.delayed => Icons.schedule_outlined,
                ServiceHealth.stale => Icons.timer_off_outlined,
                ServiceHealth.healthy => Icons.check_circle_outline,
              },
              size: 18,
              color: color,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: TextStyle(color: color, fontSize: 13),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
