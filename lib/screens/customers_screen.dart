import 'dart:async';

import 'package:flutter/material.dart';

import '../models/customer.dart';
import '../models/ledger_transaction.dart';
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
import '../widgets/tree_mark.dart';
import '../widgets/primary_button.dart';
import '../widgets/summary_card.dart';
import 'customer_form_screen.dart';
import 'monthly_report_screen.dart';
import 'quick_payment_sheet.dart';
import 'settings_screen.dart';

class CustomersScreen extends StatefulWidget {
  const CustomersScreen({super.key, required this.onOpenCustomer});

  final ValueChanged<String> onOpenCustomer;

  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  final TextEditingController _search = TextEditingController();
  String _query = '';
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
    _search.dispose();
    super.dispose();
  }

  Future<void> _addCustomer() async {
    final Customer? created = await Navigator.of(context).push<Customer>(
      MaterialPageRoute<Customer>(builder: (_) => const CustomerFormScreen()),
    );
    if (!mounted || created == null) return;
    // Straight back to the list with the new customer in it. The details
    // screen is one tap away when he wants it.
    setState(() {
      _query = '';
      _search.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette c = context.palette;
    final LedgerStore store = LedgerScope.of(context);
    final List<Customer> customers = store.customersPendingFirst(_query);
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
                  'Add your first customer and your shop ledger starts here.'),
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
                _ThisMonth(store: store),
                const SizedBox(height: 20),
                SearchBox(
                  controller: _search,
                  hint: context.tr('Search customer'),
                  onChanged: (String value) => setState(() => _query = value),
                ),
                const SizedBox(height: 20),
                SectionHeader(
                  title: _query.isEmpty
                      ? context.tr('All customers')
                      : context.tr('Search results'),
                  trailing: Text(
                    '${customers.length}',
                    style: AppText.caption.copyWith(
                      color: c.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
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
                if (customers.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 8),
                  _TodayFooter(store: store),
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

  Future<void> _pickLanguage(BuildContext context) async {
    final SettingsStore settings = SettingsScope.of(context);
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.palette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (BuildContext sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(context.tr(context.tr('Language')),
                    style: AppText.cardTitle),
                const SizedBox(height: 12),
                _LanguageRow(
                  label: context.tr(context.tr('English')),
                  selected: settings.lang == 'en',
                  onTap: () {
                    settings.setLang('en');
                    Navigator.of(sheetContext).pop();
                  },
                ),
                const SizedBox(height: 8),
                _LanguageRow(
                  label: context.tr(context.tr('Marathi')),
                  selected: settings.lang == 'mr',
                  onTap: () {
                    settings.setLang('mr');
                    Navigator.of(sheetContext).pop();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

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
          child: const Center(
            child: TreeMark(
                size: 27,
                color: Colors.white,
                style: TreeStyle.canopy,
                strokeWidth: 2.0),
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
                context.tr(context.tr('Wood shop ledger')),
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
        const SizedBox(width: 6),
        Material(
          color: c.surfaceMuted,
          borderRadius: BorderRadius.circular(11),
          child: InkWell(
            borderRadius: BorderRadius.circular(11),
            onTap: () => _pickLanguage(context),
            child: Container(
              height: 38,
              padding: const EdgeInsets.symmetric(horizontal: 11),
              alignment: Alignment.center,
              child: Text(
                settings.lang == 'mr' ? 'मराठी' : 'EN',
                style:
                    AppText.chip.copyWith(color: c.textPrimary, fontSize: 11.5),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _LanguageRow extends StatelessWidget {
  const _LanguageRow(
      {required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette c = context.palette;
    return Material(
      color: selected ? c.blueTint : c.surfaceMuted,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: <Widget>[
              Text(
                label,
                style: AppText.bodyStrong.copyWith(
                  fontSize: 15,
                  color: selected ? c.blue : c.textPrimary,
                ),
              ),
              const Spacer(),
              if (selected)
                Icon(Icons.check_circle_rounded, size: 20, color: c.blue),
            ],
          ),
        ),
      ),
    );
  }
}

class _TodayFooter extends StatelessWidget {
  const _TodayFooter({required this.store});

  final LedgerStore store;

  @override
  Widget build(BuildContext context) {
    final AppPalette c = context.palette;
    final List<LedgerTransaction> today = store.allTransactions
        .where((LedgerTransaction t) =>
            t.date.year == DateTime.now().year &&
            t.date.month == DateTime.now().month &&
            t.date.day == DateTime.now().day)
        .toList();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.surfaceMuted,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: <Widget>[
          Icon(Icons.info_outline_rounded, size: 16, color: c.textSecondary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              today.isEmpty
                  ? context.tr(
                      'No entries yet today. Tap a customer to add a transaction.')
                  : context.tr('{n} entries added today.',
                      <String, String>{'n': '${today.length}'}),
              style: AppText.caption.copyWith(color: c.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

class _ThisMonth extends StatelessWidget {
  const _ThisMonth({required this.store});

  final LedgerStore store;

  @override
  Widget build(BuildContext context) {
    final AppPalette c = context.palette;
    final DateTime month = DateTime.now();
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.border, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(context.tr('This month'),
                  style: AppText.cardTitle.copyWith(fontSize: 14.5)),
              const SizedBox(width: 6),
              Text(formatMonthYear(month),
                  style: AppText.caption.copyWith(color: c.textTertiary)),
              const Spacer(),
              InkWell(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                      builder: (_) => const MonthlyReportScreen()),
                ),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  child: Row(
                    children: <Widget>[
                      Text(
                        context.tr('View report'),
                        style: AppText.caption.copyWith(
                            color: c.blue, fontWeight: FontWeight.w600),
                      ),
                      Icon(Icons.chevron_right_rounded,
                          size: 16, color: c.blue),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: <Widget>[
              _Mini(
                label: context.tr('Received'),
                value: inr(store.receivedInMonth(month)),
                color: c.green,
              ),
              const SizedBox(width: 12),
              _Mini(
                label: context.tr('Pending'),
                value: inr(store.pendingInRange(rangeFor(TotalsPeriod.month))),
                color: c.red,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              _Mini(
                label: context.tr('New customers'),
                value: '${store.newCustomersInMonth(month)}',
                color: c.blue,
              ),
              const SizedBox(width: 12),
              _Mini(
                label: context.tr('Wood sold'),
                value: manLabel(store.woodSoldManInMonth(month)),
                color: c.textPrimary,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Mini extends StatelessWidget {
  const _Mini({required this.label, required this.value, required this.color});

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final AppPalette c = context.palette;
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style:
                AppText.caption.copyWith(color: c.textTertiary, fontSize: 11.5),
          ),
          const SizedBox(height: 5),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value,
                maxLines: 1,
                style: AppText.money.copyWith(color: color, fontSize: 15)),
          ),
        ],
      ),
    );
  }
}
