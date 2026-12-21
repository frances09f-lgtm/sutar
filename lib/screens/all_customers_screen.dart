import 'dart:async';

import 'package:flutter/material.dart';

import '../models/customer.dart';
import '../state/ledger_scope.dart';
import '../state/ledger_store.dart';
import '../state/settings_scope.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/common.dart';
import '../widgets/customer_tile.dart';
import 'quick_payment_sheet.dart';

/// Every customer in the ledger, pending first.
///
/// The home screen keeps only the first four customers so the shop totals and
/// the add button stay on one screen. The chevron in its customers header
/// opens this full list, which searches and pays exactly like the home list.
class AllCustomersScreen extends StatefulWidget {
  const AllCustomersScreen({super.key, required this.onOpenCustomer});

  final ValueChanged<String> onOpenCustomer;

  @override
  State<AllCustomersScreen> createState() => _AllCustomersScreenState();
}

class _AllCustomersScreenState extends State<AllCustomersScreen> {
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

  void _showConfirmation(String message) {
    _confirmationTimer?.cancel();
    setState(() => _confirmation = message);
    _confirmationTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _confirmation = null);
    });
  }

  /// Same tap rule as the home list: money due opens the quick payment sheet,
  /// a settled account opens the full account.
  Future<void> _openCustomer(LedgerStore store, Customer customer) async {
    final double balance = store.balanceOf(customer.id);
    if (balance <= 0.5) {
      widget.onOpenCustomer(customer.id);
      return;
    }
    final bool? paid = await QuickPaymentSheet.show(context, customer, balance);
    if (!mounted) return;
    if (paid == true) {
      _showConfirmation(context.tr('{amount} received from {name}',
          <String, String>{'amount': inr(balance), 'name': customer.name}));
    } else if (paid == false) {
      widget.onOpenCustomer(customer.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette c = context.palette;
    final LedgerStore store = LedgerScope.of(context);
    final List<Customer> customers = store.customersPendingFirst(_query);

    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        bottom: false,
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
                          _query.isEmpty
                              ? context.tr('All customers')
                              : context.tr('Search results'),
                          style: AppText.screenTitle.copyWith(fontSize: 20),
                        ),
                        Text(
                          context.tr('{n} customers',
                              <String, String>{'n': '${customers.length}'}),
                          style:
                              AppText.caption.copyWith(color: c.textSecondary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                children: <Widget>[
                  SearchBox(
                    controller: _search,
                    hint: context.tr('Search customer'),
                    onChanged: (String value) => setState(() => _query = value),
                  ),
                  const SizedBox(height: 20),
                  if (customers.isEmpty)
                    EmptyState(
                      icon: Icons.person_search_outlined,
                      title: context.tr('No customer found'),
                      message: context.tr(
                          'Try a different name, or add the customer to your ledger.'),
                    )
                  else
                    for (final Customer customer in customers)
                      CustomerTile(
                        customer: customer,
                        balance: store.balanceOf(customer.id),
                        lastTransaction: store.lastTransactionFor(customer.id),
                        lastMan: store.lastLotManFor(customer.id),
                        received: store.receivedFor(customer.id),
                        onTap: () => _openCustomer(store, customer),
                      ),
                ],
              ),
            ),
            if (_confirmation != null) _confirmationBar(c),
          ],
        ),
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
