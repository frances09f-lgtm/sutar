import 'dart:async';

import 'package:flutter/material.dart';

import '../models/customer.dart';
import '../state/ledger_scope.dart';
import '../state/ledger_store.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/common.dart';
import '../widgets/customer_tile.dart';
import '../widgets/summary_card.dart';
import 'quick_payment_sheet.dart';
import '../state/settings_scope.dart';

class PendingScreen extends StatefulWidget {
  const PendingScreen({super.key, required this.onOpenCustomer});

  final ValueChanged<String> onOpenCustomer;

  @override
  State<PendingScreen> createState() => _PendingScreenState();
}

class _PendingScreenState extends State<PendingScreen> {
  final TextEditingController _search = TextEditingController();
  String _query = '';
  String? _confirmation;
  Timer? _confirmationTimer;

  @override
  void dispose() {
    _confirmationTimer?.cancel();
    _search.dispose();
    super.dispose();
  }

  /// Confirmation sits between the list and the bottom nav, so it never covers
  /// a customer row, and clears itself after a few seconds.
  void _showConfirmation(String message) {
    _confirmationTimer?.cancel();
    setState(() => _confirmation = message);
    _confirmationTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _confirmation = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette c = context.palette;
    final LedgerStore store = LedgerScope.of(context);
    final List<Customer> customers =
        store.searchCustomers(_query, onlyPending: true);
    final List<Customer> allPending = store.pendingCustomers();

    return SafeArea(
      bottom: false,
      child: Column(
        children: <Widget>[
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              children: <Widget>[
                ScreenIntro(
                  title: context.tr('Pending'),
                  subtitle: context.tr('Customers who still owe you money'),
                ),
                const SizedBox(height: 18),
                PendingHeroCard(
                    amount: store.totalPending,
                    customerCount: allPending.length),
                const SizedBox(height: 20),
                SearchBox(
                  controller: _search,
                  hint: context.tr('Search pending customer'),
                  onChanged: (String value) => setState(() => _query = value),
                ),
                const SizedBox(height: 20),
                SectionHeader(
                  title: context.tr('Highest pending first'),
                  trailing: Text(
                    context.tr('{n} customers',
                        <String, String>{'n': '${customers.length}'}),
                    style: AppText.caption.copyWith(
                      color: c.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (customers.isEmpty)
                  EmptyState(
                    icon: store.customerCount == 0
                        ? Icons.people_outline_rounded
                        : (_query.isEmpty
                            ? Icons.task_alt_rounded
                            : Icons.search_off_rounded),
                    title: store.customerCount == 0
                        ? context.tr('No customers yet')
                        : (_query.isEmpty
                            ? context.tr('Nothing pending')
                            : context.tr('No customer found')),
                    message: store.customerCount == 0
                        ? context.tr(
                            'Add a customer first, then their dues show up here.')
                        : (_query.isEmpty
                            ? context.tr(
                                'Every customer has settled. New dues will show up here.')
                            : context.tr(
                                'No pending customer matches this search.')),
                  )
                else
                  for (final Customer customer in customers)
                    CustomerTile(
                      customer: customer,
                      balance: store.balanceOf(customer.id),
                      lastTransaction: store.lastTransactionFor(customer.id),
                      lastMan: store.lastLotManFor(customer.id),
                      received: store.receivedFor(customer.id),
                      showStatus: false,
                      onTap: () async {
                        final double amount = store.balanceOf(customer.id);
                        final bool? paid = await QuickPaymentSheet.show(
                            context, customer, amount);
                        if (!context.mounted) return;
                        if (paid == true) {
                          _showConfirmation(context.tr(
                            '{amount} received from {name}',
                            <String, String>{
                              'amount': inr(amount),
                              'name': customer.name
                            },
                          ));
                        } else if (paid == false) {
                          widget.onOpenCustomer(customer.id);
                        }
                      },
                    ),
                if (customers.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 6),
                  Text(
                    context.tr(
                        'Total pending {amount} from {n} customers.',
                        <String, String>{
                          'amount': inr(store.totalPending),
                          'n': '${allPending.length}',
                        }),
                    style: AppText.caption.copyWith(color: c.textTertiary),
                  ),
                ],
              ],
            ),
          ),
          if (_confirmation != null) _confirmationBar(c),
        ],
      ),
    );
  }

  Widget _confirmationBar(AppPalette c) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: c.green,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: <Widget>[
            Icon(Icons.check_circle_rounded,
                size: 18, color: c.onColor(c.green)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                _confirmation!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppText.bodyStrong.copyWith(
                  color: c.onColor(c.green),
                  fontSize: 13.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
