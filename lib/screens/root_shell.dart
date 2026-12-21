import 'package:flutter/material.dart';

import '../models/customer.dart';
import '../theme/app_theme.dart';
import 'customer_details_screen.dart';
import 'customer_form_screen.dart';
import 'customers_screen.dart';
import 'pending_screen.dart';
import 'summary_screen.dart';
import '../state/settings_scope.dart';
import '../widgets/press_scale.dart';

class RootShell extends StatefulWidget {
  const RootShell({super.key});

  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  int _index = 0;

  void _openCustomer(String customerId) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CustomerDetailsScreen(customerId: customerId),
      ),
    );
  }

  /// The Add customer tab opens the form straight away; a saved customer
  /// lands in the list, so the shell goes back to it.
  Future<void> _addCustomer() async {
    final Customer? created = await Navigator.of(context).push<Customer>(
      MaterialPageRoute<Customer>(builder: (_) => const CustomerFormScreen()),
    );
    if (created != null && mounted) setState(() => _index = 0);
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette c = context.palette;
    final List<Widget> pages = <Widget>[
      CustomersScreen(onOpenCustomer: _openCustomer),
      PendingScreen(onOpenCustomer: _openCustomer),
      SummaryScreen(onOpenCustomer: _openCustomer),
    ];

    return Scaffold(
      backgroundColor: c.background,
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: _BottomNav(
        index: _index,
        onChanged: (int i) => setState(() => _index = i),
        onAddCustomer: _addCustomer,
      ),
    );
  }
}

class _BottomNav extends StatelessWidget {
  const _BottomNav(
      {required this.index,
      required this.onChanged,
      required this.onAddCustomer});

  final int index;
  final ValueChanged<int> onChanged;
  final VoidCallback onAddCustomer;

  @override
  Widget build(BuildContext context) {
    final AppPalette c = context.palette;
    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.border, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: <Widget>[
              _NavItem(
                icon: Icons.people_alt_outlined,
                activeIcon: Icons.people_alt_rounded,
                label: context.tr('Customers'),
                active: index == 0,
                onTap: () => onChanged(0),
              ),
              _NavItem(
                icon: Icons.receipt_long_outlined,
                activeIcon: Icons.receipt_long_rounded,
                label: context.tr('Pending'),
                active: index == 1,
                onTap: () => onChanged(1),
              ),
              _NavItem(
                icon: Icons.pie_chart_outline_rounded,
                activeIcon: Icons.pie_chart_rounded,
                label: context.tr('Summary'),
                active: index == 2,
                onTap: () => onChanged(2),
              ),
              _NavItem(
                icon: Icons.person_add_alt_1_outlined,
                activeIcon: Icons.person_add_alt_1_rounded,
                label: context.tr('Add customer'),
                active: false,
                onTap: onAddCustomer,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette c = context.palette;
    final Color color = active ? c.blue : c.textTertiary;
    return Expanded(
      child: PressScale(
          child: InkWell(
        onTap: onTap,
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
              decoration: BoxDecoration(
                color: active ? c.blueTint : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(active ? activeIcon : icon, size: 21, color: color),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: AppText.chip.copyWith(
                color: color,
                fontSize: 10.5,
                fontWeight: active ? FontWeight.w700 : FontWeight.w600,
              ),
            ),
          ],
        ),
      )),
    );
  }
}
