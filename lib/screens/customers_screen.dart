import 'dart:async';

import 'package:flutter/material.dart';

import '../models/customer.dart';
import '../state/ledger_scope.dart';
import '../state/ledger_store.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../utils/period.dart';
import '../widgets/common.dart';
import '../state/settings_scope.dart';
import '../state/settings_store.dart';
import '../state/sync_scope.dart';
import '../data/sync_service.dart';
import '../widgets/customer_tile.dart';
import '../widgets/log_mark.dart';
import '../widgets/primary_button.dart';
import '../widgets/summary_card.dart';
import 'all_customers_screen.dart';
import 'customer_form_screen.dart';
import 'quick_payment_sheet.dart';
import 'settings_screen.dart';

/// How many customers the home screen lists. The rest stay one tap away
/// behind the chevron in the customers header.
const int _homeCustomerLimit = 4;

class CustomersScreen extends StatefulWidget {
  const CustomersScreen({super.key, required this.onOpenCustomer});

  final ValueChanged<String> onOpenCustomer;

  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  String? _confirmation;
  Timer? _confirmationTimer;

  /// Tapping a customer takes the money if money is due, and only opens the
  /// full account when there is nothing to collect.
  Future<void> _openCustomer(LedgerStore store, Customer customer) async {
    final double balance = store.balanceOf(customer.id);
    if (balance <= 0.5) {
      widget.onOpenCustomer(customer.id);
      return;
    }
    final bool? paid = await QuickPaymentSheet.show(context, customer, balance);
    if (!mounted) return;
    if (paid == true) {
      _confirmationTimer?.cancel();
      setState(() {
        _confirmation = context.tr('{amount} received from {name}',
            <String, String>{'amount': inr(balance), 'name': customer.name});
      });
      _confirmationTimer = Timer(const Duration(seconds: 3), () {
        if (mounted) setState(() => _confirmation = null);
      });
    } else if (paid == false) {
      widget.onOpenCustomer(customer.id);
    }
  }

  @override
  void dispose() {
    _confirmationTimer?.cancel();
    super.dispose();
  }

  void _openAllCustomers() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            AllCustomersScreen(onOpenCustomer: widget.onOpenCustomer),
      ),
    );
  }

  Future<void> _addCustomer() async {
    // Saving lands back here with the new customer in the list. The details
    // screen is one tap away when he wants it.
    await Navigator.of(context).push<Customer>(
      MaterialPageRoute<Customer>(builder: (_) => const CustomerFormScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette c = context.palette;
    final LedgerStore store = LedgerScope.of(context);
    final List<Customer> customers = store.customersPendingFirst('');
    // Home lists the first four customers; the chevron in the header opens
    // the full list, which is where the search lives now.
    final bool trimmed = customers.length > _homeCustomerLimit;
    final List<Customer> shown =
        trimmed ? customers.sublist(0, _homeCustomerLimit) : customers;
    final SettingsStore settings = SettingsScope.of(context);
    final PeriodRange range = settings.range;
    final String periodText = settings.periodLabelText;

    if (store.customerCount == 0) {
      return SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: <Widget>[
            const _Wordmark(),
            const _SyncBadge(),
            const SizedBox(height: 28),
            EmptyState(
              icon: Icons.storefront_outlined,
              title: context.tr('No customers yet'),
              message: context.tr(
                  'Add your first customer and your timber yard ledger starts here.'),
            ),
            const SizedBox(height: 20),
            PrimaryButton(
              label: context.tr('ADD NEW CUSTOMER'),
              icon: Icons.person_add_alt_1_rounded,
              height: 62,
              onPressed: _addCustomer,
            ),
          ],
        ),
      );
    }

    return SafeArea(
      bottom: false,
      child: Column(
        children: <Widget>[
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              children: <Widget>[
                const _Wordmark(),
                const _SyncBadge(),
                const SizedBox(height: 16),
                PendingHeroCard(
                  amount: store.pendingInRange(range),
                  customerCount: store.pendingCustomersInRange(range),
                  periodLabel: periodText,
                ),
                const SizedBox(height: 12),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: SummaryCard(
                        title: context.tr('Total received'),
                        value: inr(store.receivedInRange(range)),
                        icon: Icons.savings_outlined,
                        accent: c.green,
                        tint: c.greenTint,
                        valueSize: 22,
                        subtitle: periodText,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: SummaryCard(
                        title: context.tr('Total customers'),
                        value: '${store.customersInRange(range)}',
                        icon: Icons.people_alt_outlined,
                        accent: c.blue,
                        tint: c.blueTint,
                        valueSize: 22,
                        subtitle: periodText,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                PrimaryButton(
                  label: context.tr('ADD NEW CUSTOMER'),
                  icon: Icons.person_add_alt_1_rounded,
                  height: 62,
                  onPressed: _addCustomer,
                ),
                const SizedBox(height: 18),
                _CustomersHeader(
                  title: context.tr('All customers'),
                  count: customers.length,
                  onSeeAll: trimmed ? _openAllCustomers : null,
                ),
                for (final Customer customer in shown)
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

/// Quiet sync state: a dot and two words under the shop name.
class _SyncBadge extends StatelessWidget {
  const _SyncBadge();

  @override
  Widget build(BuildContext context) {
    final AppPalette c = context.palette;
    final SyncService? sync = SyncScope.maybeOf(context);
    if (sync == null) return const SizedBox.shrink();
    final Color dot = sync.state == SyncState.offline
        ? c.red
        : (sync.pending > 0 ? const Color(0xFFB07D2B) : c.green);
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        children: <Widget>[
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            sync.statusLabel,
            style:
                AppText.caption.copyWith(color: c.textTertiary, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _Wordmark extends StatelessWidget {
  const _Wordmark();

  @override
  Widget build(BuildContext context) {
    final AppPalette c = context.palette;
    final SettingsStore settings = SettingsScope.of(context);
    return Row(
      children: <Widget>[
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[c.blue, c.blueDark],
            ),
            borderRadius: BorderRadius.circular(15),
          ),
          child: Center(
            child: LogMark(
              size: 27,
              color: Colors.white,
              backgroundColors: <Color>[c.blue, c.blueDark],
              backgroundSize: 46,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                settings.shopName.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.screenTitle
                    .copyWith(letterSpacing: 3, fontSize: 20),
              ),
              const SizedBox(height: 2),
              Text(
                context.tr(context.tr('Timber yard ledger')),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.caption.copyWith(color: c.textSecondary),
              ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        Material(
          color: c.surfaceMuted,
          borderRadius: BorderRadius.circular(11),
          child: InkWell(
            borderRadius: BorderRadius.circular(11),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
            ),
            child: SizedBox(
              width: 38,
              height: 38,
              child: Icon(Icons.settings_outlined,
                  size: 19, color: c.textSecondary),
            ),
          ),
        ),
        const SizedBox(width: 6),
        Material(
          color: c.surfaceMuted,
          borderRadius: BorderRadius.circular(11),
          child: InkWell(
            borderRadius: BorderRadius.circular(11),
            onTap: settings.toggleDark,
            child: SizedBox(
              width: 38,
              height: 38,
              child: Icon(
                settings.isDark
                    ? Icons.light_mode_rounded
                    : Icons.dark_mode_rounded,
                size: 19,
                color: c.textSecondary,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _CustomersHeader extends StatelessWidget {
  const _CustomersHeader({
    required this.title,
    required this.count,
    this.onSeeAll,
  });

  final String title;
  final int count;
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context) {
    final AppPalette c = context.palette;
    return InkWell(
      onTap: onSeeAll,
      borderRadius: BorderRadius.circular(10),
      child: SectionHeader(
        title: title,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              '$count',
              style: AppText.caption.copyWith(
                color: c.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (onSeeAll != null) ...<Widget>[
              const SizedBox(width: 2),
              Icon(Icons.chevron_right_rounded,
                  size: 18, color: c.textSecondary),
            ],
          ],
        ),
      ),
    );
  }
}
