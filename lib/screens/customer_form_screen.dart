import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/customer.dart';
import '../models/ledger_transaction.dart';
import '../utils/formatters.dart';
import '../state/ledger_scope.dart';
import '../state/ledger_store.dart';
import '../theme/app_theme.dart';
import '../widgets/app_field.dart';
import '../widgets/common.dart';
import '../widgets/primary_button.dart';
import '../state/settings_scope.dart';

class CustomerFormScreen extends StatefulWidget {
  const CustomerFormScreen({super.key, this.customer});

  /// A fixed clock for tests, so the entry date and time in the screenshots
  /// never move. Null in the app, where the real clock is used.
  static DateTime? debugNow;

  final Customer? customer;

  bool get isEditing => customer != null;

  @override
  State<CustomerFormScreen> createState() => _CustomerFormScreenState();
}

class _CustomerFormScreenState extends State<CustomerFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _man = TextEditingController();
  final TextEditingController _amount = TextEditingController();
  TxType _firstType = TxType.pending;
  DateTime _date = CustomerFormScreen.debugNow ?? DateTime.now();

  /// True once he types an amount himself, so the shop rate stops filling it.
  bool _amountEdited = false;

  /// Fills the amount from the shop's price per मन while it is untouched.
  void _fillAmountFromRate(BuildContext context) {
    if (_amountEdited) return;
    final double rate = SettingsScope.of(context).ratePerMan;
    if (rate <= 0) return;
    final double man = parseAmount(_man.text);
    _amount.text = man > 0 ? plainAmount(man * rate) : '';
  }

  Future<void> _pickDate() async {
    final DateTime now = DateTime.now();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 1, now.month, now.day),
      helpText: context.tr('Entry date'),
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
      helpText: context.tr('Entry time'),
    );
    if (picked != null) {
      setState(() => _date = DateTime(
          _date.year, _date.month, _date.day, picked.hour, picked.minute));
    }
  }

  late final TextEditingController _name =
      TextEditingController(text: widget.customer?.name ?? '');
  late final TextEditingController _phone =
      TextEditingController(text: widget.customer?.phone ?? '');

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _man.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final LedgerStore store = LedgerScope.read(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);

    if (widget.isEditing) {
      await store.updateCustomer(
        widget.customer!.id,
        name: _name.text,
        phone: _phone.text,
      );
      if (!mounted) return;
      messenger.showSnackBar(
          SnackBar(content: Text(context.tr('Customer updated'))));
      Navigator.of(context).pop(store.customerById(widget.customer!.id));
    } else {
      final Customer created = await store.addCustomer(
        name: _name.text,
        phone: _phone.text,
      );
      if (!mounted) return;
      // An optional first entry, so the customer opens with the lot he sold
      // instead of an empty account.
      final double amount = parseAmount(_amount.text);
      if (amount > 0) {
        await store.addTransaction(
          customerId: created.id,
          type: TxType.pending,
          date: _date,
          amount: amount,
          man: parseAmount(_man.text),
          paidNow: _firstType == TxType.paid ? amount : 0,
          note: null,
        );
      }
      if (!mounted) return;
      messenger
          .showSnackBar(SnackBar(content: Text(context.tr('Customer added'))));
      Navigator.of(context).pop(created);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette c = context.palette;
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
                  Text(
                    widget.isEditing
                        ? context.tr('Edit customer')
                        : context.tr('New customer'),
                    style: AppText.screenTitle.copyWith(fontSize: 20),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
                  children: <Widget>[
                    Text(
                      widget.isEditing
                          ? context.tr(
                              'Update the name or phone number. Balances stay as they are.')
                          : context.tr(
                              'Add a customer to your wood ledger. Only the name is needed.'),
                      style: AppText.body
                          .copyWith(color: c.textSecondary, height: 1.5),
                    ),
                    const SizedBox(height: 24),
                    AppField(
                      label: context.tr('Customer name'),
                      controller: _name,
                      hint: context.tr('e.g. Rahul'),
                      autofocus: !widget.isEditing,
                      textCapitalization: TextCapitalization.words,
                      validator: (String? value) {
                        if (value == null || value.trim().isEmpty) {
                          return context.tr('Enter the customer name');
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 18),
                    AppField(
                      label: context.tr('Phone number'),
                      controller: _phone,
                      hint: context.tr('10 digit mobile number'),
                      optional: true,
                      // Digits only, never more than ten: the field itself
                      // refuses anything else, so a pasted number cannot
                      // arrive longer or with letters in it.
                      keyboardType: TextInputType.number,
                      textCapitalization: TextCapitalization.none,
                      inputFormatters: <TextInputFormatter>[
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(10),
                      ],
                      validator: (String? value) {
                        final String digits = (value ?? '').trim();
                        // The number is optional, but a typed one must be a
                        // real mobile number so calls and reminders work.
                        if (digits.isEmpty) return null;
                        if (digits.length != 10) {
                          return context.tr('Enter a 10 digit mobile number');
                        }
                        if (!RegExp(r'^[6-9]').hasMatch(digits)) {
                          return context
                              .tr('Mobile number must start with 6, 7, 8 or 9');
                        }
                        return null;
                      },
                    ),
                    if (!widget.isEditing) ...<Widget>[
                      const SizedBox(height: 26),
                      SectionHeader(
                        title: context.tr('First entry'),
                        trailing: Text(
                          context.tr('Optional'),
                          style:
                              AppText.caption.copyWith(color: c.textTertiary),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: _EntryType(
                              label: context.tr('PENDING'),
                              caption: context.tr('Wood given, money due'),
                              color: c.red,
                              tint: c.redTint,
                              selected: _firstType == TxType.pending,
                              onTap: () =>
                                  setState(() => _firstType = TxType.pending),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _EntryType(
                              label: context.tr('PAID'),
                              caption: context.tr('Paid in full now'),
                              color: c.green,
                              tint: c.greenTint,
                              selected: _firstType == TxType.paid,
                              onTap: () =>
                                  setState(() => _firstType = TxType.paid),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: _EntryDateTimeField(
                              label: context.tr('Entry date'),
                              icon: Icons.calendar_today_rounded,
                              value: formatDate(_date),
                              onTap: _pickDate,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _EntryDateTimeField(
                              label: context.tr('Time'),
                              icon: Icons.schedule_rounded,
                              value: formatTime(_date),
                              onTap: _pickTime,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      AppField(
                        label: context.tr('Size (मन)'),
                        controller: _man,
                        hint: '0',
                        suffixText: 'मन',
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        textCapitalization: TextCapitalization.none,
                        inputFormatters: <TextInputFormatter>[
                          FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                        ],
                        onChanged: (_) {
                          _fillAmountFromRate(context);
                          setState(() {});
                        },
                      ),
                      const SizedBox(height: 16),
                      AppField(
                        label: context.tr('Amount'),
                        controller: _amount,
                        hint: '0',
                        prefix: '₹ ',
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        textCapitalization: TextCapitalization.none,
                        inputFormatters: <TextInputFormatter>[
                          FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                        ],
                        onChanged: (_) {
                          // An empty amount hands it back to the shop rate.
                          _amountEdited = _amount.text.trim().isNotEmpty;
                          setState(() {});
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
                    ],
                    const SizedBox(height: 28),
                    PrimaryButton(
                      label: widget.isEditing
                          ? context.tr('SAVE CHANGES')
                          : context.tr('SAVE CUSTOMER'),
                      icon: Icons.check_rounded,
                      onPressed: _save,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A labelled date or time box, drawn the same way as the pair on the
/// Add transaction screen so the two forms read alike.
class _EntryDateTimeField extends StatelessWidget {
  const _EntryDateTimeField({
    required this.label,
    required this.icon,
    required this.value,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette c = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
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
                  Icon(icon, size: 17, color: c.textSecondary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      value,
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
          ),
        ),
      ],
    );
  }
}

class _EntryType extends StatelessWidget {
  const _EntryType({
    required this.label,
    required this.caption,
    required this.color,
    required this.tint,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String caption;
  final Color color;
  final Color tint;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette c = context.palette;
    return Material(
      color: selected ? tint : c.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
                color: selected ? color : c.border,
                width: selected ? 1.6 : 1.2),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(label,
                  style: AppText.bodyStrong.copyWith(
                    fontSize: 13.5,
                    color: selected ? color : c.textPrimary,
                    letterSpacing: 0.4,
                  )),
              const SizedBox(height: 2),
              Text(caption,
                  maxLines: 2,
                  style: AppText.caption
                      .copyWith(color: c.textSecondary, fontSize: 11)),
            ],
          ),
        ),
      ),
    );
  }
}
