import 'package:flutter/material.dart';

import '../models/balance_status.dart';
import '../theme/app_theme.dart';
import '../state/settings_scope.dart';

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status, this.compact = false});

  final BalanceStatus status;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final AppPalette c = context.palette;
    return Container(
      padding: EdgeInsets.symmetric(
          horizontal: compact ? 8 : 10, vertical: compact ? 4 : 5),
      decoration: BoxDecoration(
        color: status.tintOf(c),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        context.tr(status.label),
        style: AppText.chip
            .copyWith(color: status.colorOf(c), fontSize: compact ? 10.5 : 11),
      ),
    );
  }
}

class TypePill extends StatelessWidget {
  const TypePill({super.key, required this.paid});

  final bool paid;

  @override
  Widget build(BuildContext context) {
    final AppPalette c = context.palette;
    final Color color = paid ? c.green : c.red;
    final Color tint = paid ? c.greenTint : c.redTint;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration:
          BoxDecoration(color: tint, borderRadius: BorderRadius.circular(8)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            paid ? context.tr('PAID') : context.tr('PENDING'),
            style: AppText.chip.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}
