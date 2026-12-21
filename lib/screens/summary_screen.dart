import 'package:flutter/material.dart';

import '../models/customer.dart';
import '../state/ledger_scope.dart';
import '../state/ledger_store.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/common.dart';
import '../widgets/customer_tile.dart';
import '../widgets/summary_card.dart';
import '../state/settings_scope.dart';

class SummaryScreen extends StatelessWidget {
  const SummaryScreen({super.key, required this.onOpenCustomer});

  final ValueChanged<String> onOpenCustomer;

  @override
  Widget build(BuildContext context) {
    final AppPalette c = context.palette;
    final LedgerStore store = LedgerScope.of(context);
    final List<Customer> customers = store.searchCustomers('');

    if (store.customerCount == 0) {
      return SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: <Widget>[
            ScreenIntro(
              title: context.tr('Summary'),
              subtitle: context.tr('Your timber yard at a glance'),
            ),
            const SizedBox(height: 28),
            EmptyState(
              icon: Icons.insights_outlined,
              title: context.tr('Nothing to summarise yet'),
              message: context.tr(
                  'Once you add customers and entries, the totals appear here.'),
            ),
          ],
        ),
      );
    }

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: <Widget>[
          ScreenIntro(
            title: context.tr('Summary'),
            subtitle: context.tr('Your timber yard at a glance'),
          ),
          const SizedBox(height: 18),
          Row(
            children: <Widget>[
              Expanded(
                child: SummaryCard(
                  title: context.tr('Total pending'),
                  value: inr(store.totalPending),
                  icon: Icons.arrow_downward_rounded,
                  accent: c.red,
                  tint: c.redTint,
                  valueSize: 21,
                  subtitle: context.tr('To receive'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SummaryCard(
                  title: context.tr('Settled customers'),
                  value: '${store.settledCount}',
                  icon: Icons.task_alt_rounded,
                  accent: c.green,
                  tint: c.greenTint,
                  valueSize: 21,
                  subtitle: context.tr('Nothing pending'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: SummaryCard(
                  title: context.tr('Wood value'),
                  value: inr(store.totalWoodValue),
                  icon: Icons.forest_outlined,
                  accent: c.textPrimary,
                  tint: c.surfaceMuted,
                  valueSize: 21,
                  subtitle: context.tr('All lots given'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SummaryCard(
                  title: context.tr('Money received'),
                  value: inr(store.totalReceived),
                  icon: Icons.payments_outlined,
                  accent: c.green,
                  tint: c.greenTint,
                  valueSize: 21,
                  subtitle: context.tr('Till date'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          SectionHeader(title: context.tr('Customer balances')),
          for (final Customer customer in customers)
            CustomerTile(
              customer: customer,
              balance: store.balanceOf(customer.id),
              lastTransaction: store.lastTransactionFor(customer.id),
              lastMan: store.lastLotManFor(customer.id),
              received: store.receivedFor(customer.id),
              onTap: () => onOpenCustomer(customer.id),
            ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: c.surfaceMuted,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: c.border, width: 1.2),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(context.tr('How balances work'),
                    style: AppText.bodyStrong.copyWith(fontSize: 13.5)),
                const SizedBox(height: 8),
                Text(
                  context.tr('Balance = wood lots given − payments received. '
                      'Anything left is pending, and a payment that clears it marks the customer paid.'),
                  style: AppText.caption
                      .copyWith(color: c.textSecondary, height: 1.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
