import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/balance_status.dart';
import '../models/customer.dart';
import '../models/ledger_transaction.dart';
import '../state/ledger_scope.dart';
import '../state/ledger_store.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/app_field.dart';
import '../widgets/common.dart';
import '../widgets/primary_button.dart';
import '../state/settings_scope.dart';
import '../widgets/press_scale.dart';

class AddTransactionScreen extends StatefulWidget {
  const AddTransactionScreen({super.key, required this.customerId});

  final String customerId;

  /// The clock a new entry starts on. Tests pin it so the entry time, and the
  /// golden screenshots that show it, do not move with the wall clock.
  @visibleForTesting
  static DateTime? debugNow;

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  TxType _type = TxType.pending;
  DateTime _date = AddTransactionScreen.debugNow ?? DateTime.now();

  final TextEditingController _man = TextEditingController();
  final TextEditingController _total = TextEditingController();
  final TextEditingController _paidNow = TextEditingController();
  final TextEditingController _paidAmount = TextEditingController();
  final TextEditingController _note = TextEditingController();

  @override
  void dispose() {
    _man.dispose();
    _total.dispose();
    _paidNow.dispose();
    _paidAmount.dispose();
    _note.dispose();
    super.dispose();
  }

  double get _manValue => parseAmount(_man.text);
  double get _totalValue => parseAmount(_total.text);
  double get _paidNowValue => parseAmount(_paidNow.text);
  double get _paidAmountValue => parseAmount(_paidAmount.text);

  double get _kgValue => _manValue * 40;
  double get _remainingValue => math.max(0, _totalValue - _paidNowValue);

  /// True once he types an amount himself, so the shop rate stops filling it.
  bool _totalEdited = false;

  /// Fills the total from the shop's price per मन while the amount is still
  /// untouched, so one lot at a different price is never overwritten.
  void _fillTotalFromRate(BuildContext context) {
    if (_totalEdited) return;
    final double rate = SettingsScope.of(context).ratePerMan;
    if (rate <= 0) return;
    final double man = _manValue;
    _total.text = man > 0 ? plainAmount(man * rate) : '';
  }

  double _balanceAfter(double currentBalance) {
    final double next = _type == TxType.pending
        ? currentBalance + _remainingValue
        : currentBalance - _paidAmountValue;
    return next > 0 ? next : 0;
  }

  Future<void> _pickDate() async {
    final DateTime now = DateTime.now();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 1, now.month, now.day),
      helpText: context.tr('Transaction date'),
    );
    if (picked != null) {
      // Keep the time already chosen, so a new date never resets it.
      setState(() => _date = DateTime(
          picked.year, picked.month, picked.day, _date.hour, _date.minute));
    }
  }

  Future<void> _pickTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_date),
      helpText: context.tr('Transaction time'),
    );
    if (picked != null) {
      setState(() => _date = DateTime(
          _date.year, _date.month, _date.day, picked.hour, picked.minute));
    }
  }

  Future<void> _save(Customer customer, double currentBalance) async {
    if (!_formKey.currentState!.validate()) return;

    final LedgerStore store = LedgerScope.read(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);

    await store.addTransaction(
      customerId: customer.id,
      type: _type,
      date: _date,
      amount: _type == TxType.pending ? _totalValue : _paidAmountValue,
      man: _type == TxType.pending ? _manValue : null,
      paidNow: _type == TxType.pending ? _paidNowValue : 0,
      note: _note.text,
    );
    if (!mounted) return;

    messenger.showSnackBar(
      SnackBar(
        content: Text(
          _type == TxType.pending
              ? 'PENDING transaction saved for ${customer.name}'
              : 'PAID transaction saved for ${customer.name}',
        ),
      ),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette c = context.palette;
    final LedgerStore store = LedgerScope.of(context);
    final Customer? customer = store.customerById(widget.customerId);
    if (customer == null) {
      return Scaffold(
          body: Center(child: Text(context.tr('Customer not found'))));
    }
    final double currentBalance = store.balanceOf(customer.id);
    final bool isPending = _type == TxType.pending;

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
                          context.tr('Add transaction'),
                          style: AppText.screenTitle.copyWith(fontSize: 20),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${customer.name} · balance ${inr(currentBalance)}',
                          style: AppText.caption,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: _TypeOption(
                            label: context.tr('PAID'),
                            icon: Icons.check_circle_outline_rounded,
                            color: c.green,
                            tint: c.greenTint,
                            selected: !isPending,
                            onTap: () => setState(() => _type = TxType.paid),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _TypeOption(
                            label: context.tr('PENDING'),
                            icon: Icons.inventory_2_outlined,
                            color: c.red,
                            tint: c.redTint,
                            selected: isPending,
                            onTap: () => setState(() => _type = TxType.pending),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: _DateField(date: _date, onTap: _pickDate),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _TimeField(time: _date, onTap: _pickTime),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    if (isPending) ...<Widget>[
                      AppField(
                        label: context.tr('Lot quantity (मन)'),
                        controller: _man,
                        hint: '0',
                        suffixText: 'मन',
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        textCapitalization: TextCapitalization.none,
                        inputFormatters: <TextInputFormatter>[
                          _decimalFormatter
                        ],
                        onChanged: (_) {
                          _fillTotalFromRate(context);
                          setState(() {});
                        },
                        validator: (String? value) {
                          if (parseAmount(value ?? '') <= 0) {
                            return context.tr('Enter the lot quantity in मन');
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      ReadOnlyValueField(
                        label: context.tr('Weight in kg'),
                        value: kgLabel(_kgValue),
                        hint: context.tr('1 मन = 40 kg'),
                      ),
                      const SizedBox(height: 14),
                      AppField(
                        label: context.tr('Total amount'),
                        controller: _total,
                        hint: '0',
                        prefix: '₹ ',
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        textCapitalization: TextCapitalization.none,
                        inputFormatters: <TextInputFormatter>[
                          _decimalFormatter
                        ],
                        onChanged: (_) {
                          // An empty amount hands it back to the shop rate.
                          _totalEdited = _total.text.trim().isNotEmpty;
                          setState(() {});
                        },
                        validator: (String? value) {
                          if (parseAmount(value ?? '') <= 0) {
                            return context.tr('Enter the total wood amount');
                          }
                          return null;
                        },
                      ),
                      if (SettingsScope.of(context).ratePerMan > 0) ...<Widget>[
                        const SizedBox(height: 6),
                        Text(
                          context.tr('{rate} per मन', <String, String>{
                            'rate': inr(SettingsScope.of(context).ratePerMan),
                          }),
                          style:
                              AppText.caption.copyWith(color: c.textSecondary),
                        ),
                      ],
                      const SizedBox(height: 14),
                      AppField(
                        label: context.tr('Paid amount'),
                        controller: _paidNow,
                        hint: '0',
                        prefix: '₹ ',
                        optional: true,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        textCapitalization: TextCapitalization.none,
                        inputFormatters: <TextInputFormatter>[
                          _decimalFormatter
                        ],
                        onChanged: (_) => setState(() {}),
                        validator: (String? value) {
                          final double paid = parseAmount(value ?? '');
                          if (paid > _totalValue) {
                            return context.tr(
                                'Paid amount cannot be more than the total');
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      ReadOnlyValueField(
                        label: context.tr('Remaining pending'),
                        value: inr(_remainingValue),
                        accent: _remainingValue > 0 ? c.red : c.green,
                        hint: context.tr('Total amount minus paid amount'),
                      ),
                    ] else ...<Widget>[
                      AppField(
                        label: context.tr('Amount received'),
                        controller: _paidAmount,
                        hint: '0',
                        prefix: '₹ ',
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        textCapitalization: TextCapitalization.none,
                        inputFormatters: <TextInputFormatter>[
                          _decimalFormatter
                        ],
                        onChanged: (_) => setState(() {}),
                        validator: (String? value) {
                          if (parseAmount(value ?? '') <= 0) {
                            return context.tr('Enter the amount received');
                          }
                          return null;
                        },
                      ),
                    ],
                    const SizedBox(height: 18),
                    AppField(
                      label: context.tr('Notes'),
                      controller: _note,
                      hint: isPending
                          ? context.tr('Wood type, vehicle, remarks')
                          : context.tr('Cash, UPI, remarks'),
                      optional: true,
                      maxLines: 2,
                      textCapitalization: TextCapitalization.sentences,
                    ),
                    const SizedBox(height: 22),
                    _PreviewCard(
                      isPending: isPending,
                      man: _manValue,
                      kg: _kgValue,
                      total: _totalValue,
                      paidNow: _paidNowValue,
                      paidAmount: _paidAmountValue,
                      remaining: _remainingValue,
                      balanceAfter: _balanceAfter(currentBalance),
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
              decoration: BoxDecoration(
                color: c.surface,
                border: Border(top: BorderSide(color: c.border)),
              ),
              child: PrimaryButton(
                label: context.tr('SAVE TRANSACTION'),
                icon: Icons.check_rounded,
                color: isPending ? c.red : c.green,
                onPressed: () => _save(customer, currentBalance),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

final TextInputFormatter _decimalFormatter =
    FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'));

class _TypeOption extends StatelessWidget {
  const _TypeOption({
    required this.label,
    required this.icon,
    required this.color,
    required this.tint,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final Color tint;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette c = context.palette;
    return Material(
      color: selected ? tint : c.surface,
      borderRadius: BorderRadius.circular(16),
      child: PressScale(
          child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? color : c.border,
              width: selected ? 2 : 1.2,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Icon(icon,
                      size: 20, color: selected ? color : c.textTertiary),
                  const Spacer(),
                  if (selected)
                    Icon(Icons.check_circle_rounded, size: 18, color: color)
                  else
                    Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: c.border, width: 1.5),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                label,
                style: AppText.cardTitle.copyWith(
                  color: selected ? color : c.textPrimary,
                  letterSpacing: 0.6,
                  fontSize: 15,
                ),
              ),
            ],
          ),
        ),
      )),
    );
  }
}

class _DateField extends StatelessWidget {
  const _DateField({required this.date, required this.onTap});

  final DateTime date;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette c = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          context.tr('Date'),
          style: AppText.caption.copyWith(
            color: c.textPrimary,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 8),
        Material(
          color: c.surface,
          borderRadius: BorderRadius.circular(14),
          child: PressScale(
              child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: c.border, width: 1.2),
              ),
              child: Row(
                children: <Widget>[
                  Icon(Icons.calendar_today_rounded,
                      size: 17, color: c.textSecondary),
                  const SizedBox(width: 10),
                  // The field shares its row with the time, so the value
                  // takes what is left instead of overflowing on a narrow
                  // phone.
                  Expanded(
                    child: Text(
                      formatDate(date),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.bodyStrong.copyWith(fontSize: 15),
                    ),
                  ),
                  Icon(Icons.keyboard_arrow_down_rounded,
                      color: c.textTertiary),
                ],
              ),
            ),
          )),
        ),
      ],
    );
  }
}

class _TimeField extends StatelessWidget {
  const _TimeField({required this.time, required this.onTap});

  final DateTime time;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette c = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          context.tr('Time'),
          style: AppText.caption.copyWith(
            color: c.textPrimary,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 8),
        Material(
          color: c.surface,
          borderRadius: BorderRadius.circular(14),
          child: PressScale(
              child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: c.border, width: 1.2),
              ),
              child: Row(
                children: <Widget>[
                  Icon(Icons.schedule_rounded,
                      size: 17, color: c.textSecondary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      formatTime(time),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.bodyStrong.copyWith(fontSize: 15),
                    ),
                  ),
                  Icon(Icons.keyboard_arrow_down_rounded,
                      color: c.textTertiary),
                ],
              ),
            ),
          )),
        ),
      ],
    );
  }
}

class _PreviewCard extends StatelessWidget {
  const _PreviewCard({
    required this.isPending,
    required this.man,
    required this.kg,
    required this.total,
    required this.paidNow,
    required this.paidAmount,
    required this.remaining,
    required this.balanceAfter,
  });

  final bool isPending;
  final double man;
  final double kg;
  final double total;
  final double paidNow;
  final double paidAmount;
  final double remaining;
  final double balanceAfter;

  @override
  Widget build(BuildContext context) {
    final AppPalette c = context.palette;
    final BalanceStatus status = statusForBalance(balanceAfter);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.surfaceMuted,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.border, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                context.tr('Live calculation'),
                style: AppText.bodyStrong.copyWith(fontSize: 13.5),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: c.blueTint,
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Text(
                  context.tr('AUTO'),
                  style: AppText.chip.copyWith(color: c.blue, fontSize: 9.5),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (isPending) ...<Widget>[
            _PreviewRow(
                label: context.tr('Lot'),
                value: '${manLabel(man)} · ${kgLabel(kg)}'),
            const SizedBox(height: 10),
            _PreviewRow(label: context.tr('Total amount'), value: inr(total)),
            if (paidNow > 0) ...<Widget>[
              const SizedBox(height: 10),
              _PreviewRow(
                label: context.tr('Paid now'),
                value: '− ${inr(paidNow)}',
                color: c.green,
              ),
            ],
            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 12),
            _PreviewRow(
              label: context.tr('Pending amount'),
              value: inr(remaining),
              color: c.red,
              strong: true,
            ),
          ] else ...<Widget>[
            _PreviewRow(
              label: context.tr('Amount received'),
              value: inr(paidAmount),
              color: c.green,
              strong: true,
            ),
            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 10),
          _PreviewRow(
            label: context.tr('Balance after saving'),
            value: inr(balanceAfter),
            color: status.colorOf(c),
            strong: true,
          ),
        ],
      ),
    );
  }
}

class _PreviewRow extends StatelessWidget {
  const _PreviewRow({
    required this.label,
    required this.value,
    this.color,
    this.strong = false,
  });

  final String label;
  final String value;
  final Color? color;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final AppPalette c = context.palette;
    return Row(
      children: <Widget>[
        Text(
          label,
          style: AppText.caption.copyWith(
            color: c.textSecondary,
            fontWeight: strong ? FontWeight.w600 : FontWeight.w500,
            fontSize: 12.5,
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: strong
              ? AppText.money
                  .copyWith(fontSize: 15, color: color ?? c.textPrimary)
              : AppText.bodyStrong
                  .copyWith(fontSize: 13.5, color: color ?? c.textPrimary),
        ),
      ],
    );
  }
}
