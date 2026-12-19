import 'package:flutter/material.dart';

import '../models/ledger_transaction.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'status_chip.dart';
import '../state/settings_scope.dart';

class TransactionCard extends StatelessWidget {
  const TransactionCard({
    super.key,
    required this.transaction,
    required this.balanceAfter,
  });

  final LedgerTransaction transaction;
  final double balanceAfter;

  @override
  Widget build(BuildContext context) {
    final AppPalette c = context.palette;
    final bool paid = transaction.isPaid;
    final Color accent = paid ? c.green : c.red;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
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
              TypePill(paid: paid),
              const Spacer(),
              Text(formatDate(transaction.date), style: AppText.caption),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      inr(transaction.amount),
                      style: AppText.displaySmall
                          .copyWith(fontSize: 22, color: accent),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      paid
                          ? context.tr('Payment received')
                          : context.tr('Wood lot value'),
                      style: AppText.caption.copyWith(color: c.textTertiary),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  Text(
                    context.tr('Balance after'),
                    style: AppText.caption.copyWith(color: c.textTertiary),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    inr(balanceAfter),
                    style: AppText.money
                        .copyWith(fontSize: 15, color: c.textPrimary),
                  ),
                ],
              ),
            ],
          ),
          if (!paid) ...<Widget>[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                _MetaChip(
                  icon: Icons.inventory_2_outlined,
                  label: manLabel(transaction.man ?? 0),
                ),
                _MetaChip(
                  icon: Icons.scale_outlined,
                  label: kgLabel(transaction.kg),
                ),
                if (transaction.paidNow > 0)
                  _MetaChip(
                    icon: Icons.check_circle_outline,
                    label: context.tr('{n} paid now',
                        <String, String>{'n': inr(transaction.paidNow)}),
                    color: c.green,
                  ),
              ],
            ),
          ],
          if (transaction.note != null) ...<Widget>[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: c.surfaceMuted,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                transaction.note!,
                style: AppText.caption.copyWith(color: c.textSecondary),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.icon, required this.label, this.color});

  final IconData icon;
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final AppPalette c = context.palette;
    final Color base = color ?? c.textSecondary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: c.surfaceMuted,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 13, color: base),
          const SizedBox(width: 5),
          Text(
            label,
            style: AppText.caption.copyWith(
                color: base, fontWeight: FontWeight.w600, fontSize: 11.5),
          ),
        ],
      ),
    );
  }
}
