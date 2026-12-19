import 'package:flutter/material.dart';

import '../theme/app_palette.dart';

/// A customer owes money, has cleared it, or has nothing on the books yet.
enum BalanceStatus { pending, paid, noEntries }

/// A brand new customer has no lots and no payments, which looks like a zero
/// balance. That is not "Paid": it is an empty account.
BalanceStatus statusForBalance(double balance, {bool hasEntries = true}) {
  if (!hasEntries) return BalanceStatus.noEntries;
  return balance > 0.5 ? BalanceStatus.pending : BalanceStatus.paid;
}

extension BalanceStatusX on BalanceStatus {
  String get label {
    switch (this) {
      case BalanceStatus.pending:
        return 'Pending';
      case BalanceStatus.paid:
        return 'Paid';
      case BalanceStatus.noEntries:
        return 'No entries yet';
    }
  }

  Color colorOf(AppPalette p) {
    switch (this) {
      case BalanceStatus.pending:
        return p.red;
      case BalanceStatus.paid:
        return p.green;
      case BalanceStatus.noEntries:
        return p.textTertiary;
    }
  }

  Color tintOf(AppPalette p) {
    switch (this) {
      case BalanceStatus.pending:
        return p.redTint;
      case BalanceStatus.paid:
        return p.greenTint;
      case BalanceStatus.noEntries:
        return p.surfaceMuted;
    }
  }
}
