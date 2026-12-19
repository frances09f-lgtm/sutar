import 'package:flutter/material.dart';

import '../models/ledger_transaction.dart';
import '../state/ledger_scope.dart';
import '../state/ledger_store.dart';
import '../state/settings_scope.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/common.dart';
import '../widgets/summary_card.dart';

class MonthlyReportScreen extends StatelessWidget {
  const MonthlyReportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppPalette c = context.palette;
    final LedgerStore store = LedgerScope.of(context);
    final DateTime month = DateTime.now();
    final List<LedgerTransaction> entries = store.transactionsInMonth(month);

    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
              child: Row(
                children: <Widget>[
                  const AppBackButton(),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(context.tr('Monthly report'),
                            style: AppText.screenTitle.copyWith(fontSize: 20)),
                        Text(formatMonthYear(month), style: AppText.caption),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: SummaryCard(
                          title: context.tr('Money received'),
                          value: inr(store.receivedInMonth(month)),
                          icon: Icons.payments_outlined,
                          accent: c.green,
                          tint: c.greenTint,
                          valueSize: 20,
                          subtitle: context.tr('This month'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: SummaryCard(
                          title: context.tr('Pending'),
                          value: inr(store.totalPending),
                          icon: Icons.receipt_long_outlined,
                          accent: c.red,
                          tint: c.redTint,
                          valueSize: 20,
                          subtitle: context.tr('Right now'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: SummaryCard(
                          title: context.tr('New customers'),
                          value: '${store.newCustomersInMonth(month)}',
                          icon: Icons.person_add_alt_1_outlined,
                          accent: c.blue,
                          tint: c.blueTint,
                          valueSize: 20,
                          subtitle: context.tr('This month'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: SummaryCard(
                          title: context.tr('Wood sold'),
                          value: manLabel(store.woodSoldManInMonth(month)),
                          icon: Icons.forest_outlined,
                          accent: c.textPrimary,
                          tint: c.surfaceMuted,
                          valueSize: 20,
                          subtitle: inr(store.woodValueInMonth(month)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  SectionHeader(
                    title: context.tr('This month\'s entries'),
                    trailing: Text(
                      context.tr('{n} entries',
                          <String, String>{'n': '${entries.length}'}),
                      style: AppText.caption.copyWith(
                          color: c.textSecondary, fontWeight: FontWeight.w600),
                    ),
                  ),
                  if (entries.isEmpty)
                    EmptyState(
                      icon: Icons.receipt_long_outlined,
                      title: context.tr('No entries this month'),
                      message: context
                          .tr('New lots and payments will show up here.'),
                    )
                  else
                    for (final LedgerTransaction tx in entries)
                      _EntryRow(
                          tx: tx,
                          name: store.customerById(tx.customerId)?.name ?? ''),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EntryRow extends StatelessWidget {
  const _EntryRow({required this.tx, required this.name});

  final LedgerTransaction tx;
  final String name;

  @override
  Widget build(BuildContext context) {
    final AppPalette c = context.palette;
    final bool paid = tx.isPaid;
    final Color color = paid ? c.green : c.red;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.border, width: 1.2),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(name, style: AppText.bodyStrong.copyWith(fontSize: 14.5)),
                const SizedBox(height: 3),
                Text(
                  paid
                      ? '${context.tr('PAID')} · ${formatDate(tx.date)}'
                      : '${context.tr('PENDING')} · ${manLabel(tx.man ?? 0)} · ${formatDate(tx.date)}',
                  style: AppText.caption.copyWith(color: c.textSecondary),
                ),
              ],
            ),
          ),
          Text(
            inr(tx.amount),
            style: AppText.money.copyWith(color: color, fontSize: 15),
          ),
        ],
      ),
    );
  }
}
