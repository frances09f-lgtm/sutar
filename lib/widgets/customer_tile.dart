import 'package:flutter/material.dart';

import '../models/balance_status.dart';
import '../models/customer.dart';
import '../models/ledger_transaction.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'status_chip.dart';
import '../state/settings_scope.dart';
import 'press_scale.dart';

class CustomerTile extends StatelessWidget {
  const CustomerTile({
    super.key,
    required this.customer,
    required this.balance,
    required this.lastTransaction,
    required this.onTap,
    this.showStatus = true,
    this.lastMan,
    this.received = 0,
  });

  final Customer customer;
  final double balance;

  /// Total money already received from this customer. A settled row shows
  /// this, not the zero balance.
  final double received;
  final LedgerTransaction? lastTransaction;
  final VoidCallback onTap;
  final bool showStatus;
  final double? lastMan;

  @override
  Widget build(BuildContext context) {
    final AppPalette c = context.palette;
    // No entries yet is its own state: a new customer is not "Paid".
    final bool hasEntries = lastTransaction != null;
    final BalanceStatus status =
        statusForBalance(balance, hasEntries: hasEntries);
    final Color amountColor = status.colorOf(c);
    // Pending customers show what they still owe; settled customers show what
    // they paid, so a cleared row never reads as Rs 0.
    final double amount = status == BalanceStatus.paid ? received : balance;

    final LedgerTransaction? last = lastTransaction;
    String subtitle;
    if (last == null) {
      subtitle = context.tr('No transactions yet');
    } else {
      final double? man = lastMan ?? (last.isPending ? last.man : null);
      subtitle = man == null
          ? relativeDay(last.date)
          : '${relativeDay(last.date)} · ${manLabel(man)}';
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: c.surface,
        borderRadius: BorderRadius.circular(18),
        child: PressScale(
            child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: c.border, width: 1.2),
            ),
            child: Row(
              children: <Widget>[
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: status.tintOf(c),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    customer.initials,
                    style: AppText.bodyStrong.copyWith(
                      color: status.colorOf(c),
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        customer.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.bodyStrong.copyWith(fontSize: 15),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.caption.copyWith(color: c.textSecondary),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: <Widget>[
                    if (hasEntries)
                      Text(
                        inr(amount),
                        style: AppText.money
                            .copyWith(color: amountColor, fontSize: 16),
                      )
                    else
                      Text(
                        context.tr('New'),
                        style: AppText.caption.copyWith(
                          color: c.textTertiary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    const SizedBox(height: 5),
                    if (showStatus) StatusChip(status: status, compact: true),
                  ],
                ),
              ],
            ),
          ),
        )),
      ),
    );
  }
}
