import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../state/settings_scope.dart';

class SummaryCard extends StatelessWidget {
  const SummaryCard({
    super.key,
    required this.title,
    required this.value,
    this.icon,
    this.accent,
    this.tint,
    this.subtitle,
    this.valueSize = 24,
  });

  final String title;
  final String value;
  final IconData? icon;
  final Color? accent;
  final Color? tint;
  final String? subtitle;
  final double valueSize;

  @override
  Widget build(BuildContext context) {
    final AppPalette c = context.palette;
    final Color accentColor = accent ?? c.blue;
    final Color tintColor = tint ?? c.blueTint;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.border, width: 1.2),
        boxShadow: c.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              if (icon != null)
                Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                      color: tintColor, borderRadius: BorderRadius.circular(8)),
                  child: Icon(icon, size: 15, color: accentColor),
                ),
              if (icon != null) const SizedBox(width: 7),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.caption.copyWith(
                    color: c.textSecondary,
                    fontWeight: FontWeight.w600,
                    fontSize: 11.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: AppText.displaySmall
                  .copyWith(fontSize: valueSize, color: accentColor),
            ),
          ),
          if (subtitle != null) ...<Widget>[
            const SizedBox(height: 4),
            Text(subtitle!,
                style: AppText.caption.copyWith(color: c.textTertiary)),
          ],
        ],
      ),
    );
  }
}

/// The large red-tinted card that carries the total pending amount.
class PendingHeroCard extends StatelessWidget {
  const PendingHeroCard({
    super.key,
    required this.amount,
    required this.customerCount,
    this.periodLabel,
  });

  final double amount;
  final int customerCount;

  /// Which stretch of time the amount counts, shown on the card so a number
  /// never sits there without saying what it covers.
  final String? periodLabel;

  @override
  Widget build(BuildContext context) {
    final AppPalette c = context.palette;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[c.heroStart, c.heroEnd],
        ),
        borderRadius: BorderRadius.circular(22),
        border: c.isDark ? Border.all(color: c.border, width: 1) : null,
        boxShadow: <BoxShadow>[
          BoxShadow(
              color: c.heroShadow, blurRadius: 20, offset: const Offset(0, 8)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.account_balance_wallet_outlined,
                    size: 18, color: Colors.white),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  context.tr('Total pending'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.caption.copyWith(
                    color: Colors.white.withValues(alpha: 0.72),
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: c.red.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  context.tr('TO RECEIVE'),
                  style: AppText.chip.copyWith(
                    color: const Color(0xFFFF8A80),
                    fontSize: 10,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              formatMoney(amount),
              maxLines: 1,
              style: AppText.moneyLarge(Colors.white).copyWith(fontSize: 36),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  customerCount == 1
                      ? context.tr('From 1 customer')
                      : context.tr('From {n} customers',
                          <String, String>{'n': '$customerCount'}),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.caption.copyWith(
                    color: Colors.white.withValues(alpha: 0.6),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              if (periodLabel != null) ...<Widget>[
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    periodLabel!,
                    style: AppText.chip.copyWith(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontSize: 10,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

String formatMoney(double value) => inr(value);
