import 'package:flutter/material.dart';

import '../models/customer.dart';
import '../models/ledger_transaction.dart';
import '../state/ledger_scope.dart';
import '../state/ledger_store.dart';
import '../state/settings_scope.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/press_scale.dart';

/// Popup used from the Pending tab: shows who the customer is and takes the
/// full pending amount in one tap.
class QuickPaymentSheet extends StatelessWidget {
  const QuickPaymentSheet(
      {super.key, required this.customer, required this.pending});

  final Customer customer;
  final double pending;

  static Future<bool?> show(
      BuildContext context, Customer customer, double pending) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.palette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => QuickPaymentSheet(customer: customer, pending: pending),
    );
  }

  Future<void> _payFull(BuildContext context) async {
    await LedgerScope.read(context).addTransaction(
      customerId: customer.id,
      type: TxType.paid,
      date: DateTime.now(),
      amount: pending,
    );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette c = context.palette;
    final LedgerStore store = LedgerScope.of(context);
    final DateTime? lotDate = store.pendingLotDateFor(customer.id);

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 10,
        bottom: 18 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Center(
            child: Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                  color: c.border, borderRadius: BorderRadius.circular(2)),
            ),
          ),
          const SizedBox(height: 18),
          Text(customer.name,
              style: AppText.screenTitle.copyWith(fontSize: 20)),
          if (lotDate != null) ...<Widget>[
            const SizedBox(height: 2),
            Text(formatDate(lotDate),
                style: AppText.caption.copyWith(color: c.textSecondary)),
          ],
          const SizedBox(height: 14),
          Row(
            children: <Widget>[
              Text(context.tr('Size'), style: AppText.caption),
              const SizedBox(width: 10),
              Text(manLabel(store.manSoldFor(customer.id)),
                  style: AppText.money.copyWith(fontSize: 18)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Text(context.tr('Amount pending'), style: AppText.caption),
              const SizedBox(width: 10),
              Text(inr(pending),
                  style: AppText.money.copyWith(color: c.red, fontSize: 20)),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: Material(
              color: c.green,
              borderRadius: BorderRadius.circular(16),
              child: PressScale(
                  child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => _payFull(context),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Icon(Icons.check_circle_rounded,
                        size: 20, color: c.onColor(c.green)),
                    const SizedBox(width: 8),
                    Text(
                      context.tr('PAID'),
                      style: AppText.button.copyWith(
                          color: c.onColor(c.green), letterSpacing: 0.5),
                    ),
                  ],
                ),
              )),
            ),
          ),
          const SizedBox(height: 4),
          Center(
            child: TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(
                context.tr('Open full account'),
                style:
                    AppText.bodyStrong.copyWith(color: c.blue, fontSize: 13.5),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
