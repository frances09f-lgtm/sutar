import 'package:flutter/material.dart';

import '../models/balance_status.dart';
import '../models/customer.dart';
import '../models/ledger_transaction.dart';
import '../state/ledger_scope.dart';
import '../state/ledger_store.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/common.dart';
import '../widgets/primary_button.dart';
import '../widgets/status_chip.dart';
import '../widgets/transaction_card.dart';
import 'add_transaction_screen.dart';
import 'customer_form_screen.dart';
import '../state/settings_scope.dart';
import '../widgets/press_scale.dart';

class CustomerDetailsScreen extends StatelessWidget {
  const CustomerDetailsScreen({super.key, required this.customerId});

  final String customerId;

  Future<void> _addTransaction(BuildContext context, Customer customer) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AddTransactionScreen(customerId: customer.id),
      ),
    );
  }

  Future<void> _editCustomer(BuildContext context, Customer customer) async {
    await Navigator.of(context).push(
      MaterialPageRoute<Customer>(
        builder: (_) => CustomerFormScreen(customer: customer),
      ),
    );
  }

  Future<void> _deleteCustomer(BuildContext context, Customer customer) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        backgroundColor: dialogContext.palette.surface,
        title: Text(context
            .tr('Delete {name}?', <String, String>{'name': customer.name})),
        content: Text(context.tr(
            'Every lot and payment on this account is deleted with it. This cannot be undone.')),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(context.tr('Cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(context.tr('Delete'),
                style: TextStyle(color: dialogContext.palette.red)),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final LedgerStore store = LedgerScope.read(context);
    final NavigatorState navigator = Navigator.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    await store.deleteCustomer(customer.id);
    if (!context.mounted) return;
    messenger.showSnackBar(SnackBar(
      content: Text(context
          .tr('{name} deleted', <String, String>{'name': customer.name})),
    ));
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette c = context.palette;
    final LedgerStore store = LedgerScope.of(context);
    final Customer? customer = store.customerById(customerId);

    if (customer == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(context.tr('Customer not found'))),
      );
    }

    final double balance = store.balanceOf(customer.id);
    final List<LedgerTransaction> history = store.transactionsFor(customer.id);
    final BalanceStatus status =
        statusForBalance(balance, hasEntries: history.isNotEmpty);
    final Map<String, double> running = store.runningBalances(customer.id);

    double woodValue = 0;
    double received = 0;
    int lots = 0;
    for (final LedgerTransaction t in history) {
      if (t.isPending) {
        woodValue += t.amount;
        lots += 1;
      }
      received += t.received;
    }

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
                        Text(
                          customer.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.screenTitle.copyWith(fontSize: 20),
                        ),
                        if (customer.phone != null) ...<Widget>[
                          const SizedBox(height: 2),
                          Text(customer.phone!, style: AppText.caption),
                        ],
                      ],
                    ),
                  ),
                  Material(
                    color: c.surfaceMuted,
                    borderRadius: BorderRadius.circular(12),
                    child: PressScale(
                        child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => _deleteCustomer(context, customer),
                      child: SizedBox(
                        width: 40,
                        height: 40,
                        child: Icon(Icons.delete_outline_rounded,
                            size: 19, color: c.red),
                      ),
                    )),
                  ),
                  const SizedBox(width: 8),
                  Material(
                    color: c.surfaceMuted,
                    borderRadius: BorderRadius.circular(12),
                    child: PressScale(
                        child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => _editCustomer(context, customer),
                      child: SizedBox(
                        width: 40,
                        height: 40,
                        child: Icon(Icons.edit_outlined,
                            size: 19, color: c.textPrimary),
                      ),
                    )),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                children: <Widget>[
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: c.surface,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: c.border, width: 1.2),
                      boxShadow: c.cardShadow,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Text(
                              context.tr('Current balance'),
                              style: AppText.caption.copyWith(
                                color: c.textSecondary,
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                            const Spacer(),
                            StatusChip(status: status),
                          ],
                        ),
                        const SizedBox(height: 10),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            inr(balance),
                            maxLines: 1,
                            style: AppText.moneyLarge(status.colorOf(c)),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          status == BalanceStatus.pending
                              ? context.tr('To be received from {name}',
                                  <String, String>{'name': customer.name})
                              : context.tr('All settled, nothing due'),
                          style:
                              AppText.caption.copyWith(color: c.textSecondary),
                        ),
                        const SizedBox(height: 16),
                        const Divider(),
                        const SizedBox(height: 14),
                        Row(
                          children: <Widget>[
                            _MiniStat(
                                label: context.tr('Lots given'),
                                value: '$lots'),
                            const SizedBox(width: 10),
                            _MiniStat(
                                label: context.tr('Wood value'),
                                value: inr(woodValue)),
                            const SizedBox(width: 10),
                            _MiniStat(
                                label: context.tr('Received'),
                                value: inr(received)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  PrimaryButton(
                    label: context.tr('ADD TRANSACTION'),
                    icon: Icons.add_rounded,
                    onPressed: () => _addTransaction(context, customer),
                  ),
                  const SizedBox(height: 24),
                  SectionHeader(
                    title: context.tr('Transaction history'),
                    trailing: Text(
                      history.isEmpty
                          ? context.tr('No entries')
                          : context.tr('{n} entries',
                              <String, String>{'n': '${history.length}'}),
                      style: AppText.caption.copyWith(
                        color: c.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (history.isEmpty)
                    EmptyState(
                      icon: Icons.receipt_long_outlined,
                      title: context.tr('No transactions yet'),
                      message: context.tr(
                          'Add the first wood lot or payment for this customer.'),
                    )
                  else
                    for (final LedgerTransaction tx in history)
                      TransactionCard(
                        transaction: tx,
                        balanceAfter: running[tx.id] ?? 0,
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

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final AppPalette c = context.palette;
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            label,
            style:
                AppText.caption.copyWith(color: c.textTertiary, fontSize: 11),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: AppText.bodyStrong.copyWith(fontSize: 13.5),
            ),
          ),
        ],
      ),
    );
  }
}
