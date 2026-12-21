import 'dart:io';

import 'package:flutter/material.dart';

import '../state/ledger_scope.dart';
import '../state/ledger_store.dart';
import '../state/settings_scope.dart';
import '../state/settings_store.dart';
import '../utils/formatters.dart';
import '../data/sync_service.dart';
import '../data/updater.dart';
import '../widgets/update_dialog.dart';
import '../state/sync_scope.dart';
import '../utils/backup.dart';
import '../data/reminders.dart';
import '../utils/period.dart';
import '../widgets/common.dart';
import '../theme/app_theme.dart';
import '../widgets/press_scale.dart';

/// Shop-level settings. Kept deliberately short: a timber yard ledger, not an
/// accounting package.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  // ------------------------------------------------------------- shop name

  Future<void> _editShopName(BuildContext context) async {
    final SettingsStore settings = SettingsScope.of(context);
    final TextEditingController controller =
        TextEditingController(text: settings.shopName);
    final String? name = await showDialog<String>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        backgroundColor: dialogContext.palette.surface,
        title: Text(context.tr('Timber Yard Name')),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(hintText: context.tr('Timber Yard Name')),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(context.tr('Cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
            child: Text(context.tr('Save')),
          ),
        ],
      ),
    );
    controller.dispose();
    if (name == null || name.trim().isEmpty) return;
    await settings.setShopName(name);
  }

  // ------------------------------------------------------------- rate per मन

  /// The shop's own price for one मन, which fills the amount in the forms.
  Future<void> _editRate(BuildContext context) async {
    final SettingsStore settings = SettingsScope.of(context);
    final TextEditingController controller =
        TextEditingController(text: plainAmount(settings.ratePerMan));
    final String? typed = await showDialog<String>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        backgroundColor: dialogContext.palette.surface,
        title: Text(context.tr('Rate per मन')),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            prefixText: '₹ ',
            suffixText: context.tr('per मन'),
            hintText: '360',
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(context.tr('Cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
            child: Text(context.tr('Save')),
          ),
        ],
      ),
    );
    controller.dispose();
    if (typed == null) return;
    final double rate = parseAmount(typed);
    if (rate <= 0) return;
    await settings.setRatePerMan(rate);
  }

  // ------------------------------------------------------- simple choices

  Future<void> _pickOption(
    BuildContext context, {
    required String title,
    required Map<String, String> options,
    required String current,
    required Future<void> Function(String) onPick,
  }) async {
    final String? picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: context.palette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (BuildContext sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(title, style: AppText.cardTitle),
              const SizedBox(height: 14),
              for (final MapEntry<String, String> option
                  in options.entries) ...<Widget>[
                _ChoiceRow(
                  label: option.value,
                  selected: current == option.key,
                  onTap: () => Navigator.of(sheetContext).pop(option.key),
                ),
                const SizedBox(height: 8),
              ],
            ],
          ),
        ),
      ),
    );
    if (picked != null) await onPick(picked);
  }

  Future<void> _pickDateStyle(BuildContext context) async {
    final SettingsStore settings = SettingsScope.of(context);
    await _pickOption(
      context,
      title: context.tr('Date format'),
      options: const <String, String>{
        'dmy': 'DD/MM/YYYY',
        'dMy': '02 Dec 2026'
      },
      current: settings.dateStyle,
      onPick: settings.setDateStyle,
    );
  }

  Future<void> _pickWeightUnit(BuildContext context) async {
    final SettingsStore settings = SettingsScope.of(context);
    await _pickOption(
      context,
      title: context.tr('Weight unit'),
      options: <String, String>{
        'man': context.tr('मन (1 मन = 40 kg)'),
        'kg': context.tr('Kilograms'),
      },
      current: settings.weightUnit,
      onPick: settings.setWeightUnit,
    );
  }

  Future<void> _pickLanguage(BuildContext context) async {
    final SettingsStore settings = SettingsScope.of(context);
    await _pickOption(
      context,
      title: context.tr('Language'),
      options: <String, String>{
        'en': context.tr('English'),
        'mr': context.tr('Marathi'),
      },
      current: settings.lang,
      onPick: settings.setLang,
    );
  }

  // -------------------------------------------------------------- reminders

  Future<void> _toggleReminders(BuildContext context) async {
    final SettingsStore settings = SettingsScope.of(context);
    final bool next = !settings.remindersOn;
    if (next) await ReminderService.requestPermission();
    await settings.setRemindersOn(next);
    await ReminderService.sync(
        store: LedgerScope.read(context), settings: settings);
  }

  Future<void> _pickReminderDays(BuildContext context) async {
    final SettingsStore settings = SettingsScope.of(context);
    await _pickOption(
      context,
      title: context.tr('Remind after'),
      options: <String, String>{
        for (final int days in <int>[3, 7, 10, 15, 20, 30])
          '$days': context.tr('{days} days', <String, String>{'days': '$days'}),
      },
      current: '${settings.reminderDays}',
      onPick: (String value) async {
        await settings.setReminderDays(int.parse(value));
        await ReminderService.sync(
            store: LedgerScope.read(context), settings: settings);
      },
    );
  }

  Future<void> _pickReminderTime(BuildContext context) async {
    final SettingsStore settings = SettingsScope.of(context);
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
          hour: settings.reminderHour, minute: settings.reminderMinute),
      helpText: context.tr('Reminder time'),
    );
    if (picked == null) return;
    await settings.setReminderTime(picked.hour, picked.minute);
    await ReminderService.sync(
        store: LedgerScope.read(context), settings: settings);
  }

  // ---------------------------------------------------------------- totals

  Future<void> _pickPeriod(BuildContext context) async {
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
                Text(context.tr('Totals from'), style: AppText.cardTitle),
                const SizedBox(height: 4),
                Text(
                  context.tr('Which period the home totals count'),
                  style: AppText.caption
                      .copyWith(color: context.palette.textSecondary),
                ),
                const SizedBox(height: 14),
                for (final TotalsPeriod period
                    in TotalsPeriod.values) ...<Widget>[
                  _ChoiceRow(
                    label: context.tr(periodTitle(period)),
                    selected: settings.period == period,
                    onTap: () async {
                      Navigator.of(sheetContext).pop();
                      if (period == TotalsPeriod.custom) {
                        if (!context.mounted) return;
                        final DateTime now = DateTime.now();
                        final DateTimeRange? picked = await showDateRangePicker(
                          context: context,
                          firstDate: DateTime(now.year - 5),
                          lastDate: now,
                          initialDateRange: DateTimeRange(
                            start: settings.periodStart ??
                                DateTime(now.year, now.month, 1),
                            end: settings.periodEnd ?? now,
                          ),
                        );
                        if (picked != null) {
                          await settings.setPeriod(TotalsPeriod.custom,
                              start: picked.start, end: picked.end);
                        }
                      } else {
                        await settings.setPeriod(period);
                      }
                    },
                  ),
                  const SizedBox(height: 8),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  // -------------------------------------------------------- backup/restore

  Future<void> _backupSheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.palette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (BuildContext sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(context.tr('Backup & Restore'), style: AppText.cardTitle),
              const SizedBox(height: 4),
              Text(
                context.tr('One file with every customer, lot and payment.'),
                style: AppText.caption
                    .copyWith(color: context.palette.textSecondary),
              ),
              const SizedBox(height: 14),
              _ChoiceRow(
                label: context.tr('Back up now'),
                selected: false,
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _runBackup(context);
                },
              ),
              const SizedBox(height: 8),
              _ChoiceRow(
                label: context.tr('Restore from a file'),
                selected: false,
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _restore(context);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _runBackup(BuildContext context) async {
    final LedgerStore store = LedgerScope.read(context);
    final SettingsStore settings = SettingsScope.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    try {
      final File file =
          await BackupService.writeBackup(store: store, settings: settings);
      await BackupService.shareFiles(
        <File>[file],
        subject: 'SUTAR backup',
        text: context.tr('SUTAR backup. Keep this file safe.'),
      );
    } catch (error) {
      messenger.showSnackBar(SnackBar(
        content: Text(context
            .tr('Backup failed: {error}', <String, String>{'error': '$error'})),
      ));
    }
  }

  Future<void> _restore(BuildContext context) async {
    final LedgerStore store = LedgerScope.read(context);
    final SettingsStore settings = SettingsScope.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    try {
      final BackupContents? contents = await BackupService.pickBackup();
      if (contents == null || !context.mounted) return;
      final bool? go = await showDialog<bool>(
        context: context,
        builder: (BuildContext dialogContext) => AlertDialog(
          backgroundColor: dialogContext.palette.surface,
          title: Text(context.tr('Restore this backup?')),
          content: Text(context.tr(
            'It replaces the customers and entries on this phone with {n} customers and {m} entries from the file.',
            <String, String>{
              'n': '${contents.customers.length}',
              'm': '${contents.transactions.length}',
            },
          )),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(context.tr('Cancel')),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(context.tr('Restore')),
            ),
          ],
        ),
      );
      if (go != true) return;
      await store.replaceAll(
        customers: contents.customers,
        transactions: contents.transactions,
      );
      if (contents.settings.isNotEmpty) {
        await settings.restoreFromBackup(contents.settings);
      }
      messenger.showSnackBar(SnackBar(
        content: Text(context.tr('Restored {n} customers', <String, String>{
          'n': '${contents.customers.length}',
        })),
      ));
    } catch (error) {
      messenger.showSnackBar(SnackBar(
        content: Text(context.tr('Could not read that file: {error}',
            <String, String>{'error': '$error'})),
      ));
    }
  }

  // --------------------------------------------------------------- reports

  Future<void> _exportReports(BuildContext context) async {
    final LedgerStore store = LedgerScope.read(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    try {
      final File customers = await BackupService.writeCustomersCsv(store);
      final File entries = await BackupService.writeEntriesCsv(store);
      await BackupService.shareFiles(
        <File>[customers, entries],
        subject: 'SUTAR report',
        text: context.tr('Customer balances and every payment, as CSV.'),
      );
    } catch (error) {
      messenger.showSnackBar(SnackBar(
        content: Text(context
            .tr('Export failed: {error}', <String, String>{'error': '$error'})),
      ));
    }
  }

  Future<void> _cloudSyncInfo(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        backgroundColor: dialogContext.palette.surface,
        title: Text(context.tr('Cloud Sync')),
        content: Text(_syncInfoText(context)),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(context.tr('OK')),
          ),
        ],
      ),
    );
  }

  String _syncInfoText(BuildContext context) {
    final SyncService? sync = SyncScope.maybeOf(context);
    if (sync == null) {
      return context.tr('Not connected on this device.');
    }
    final String pending = sync.pending == 0
        ? context.tr('Everything is in the cloud copy.')
        : context.tr('{n} changes are waiting to go up.', <String, String>{
            'n': '${sync.pending}',
          });
    final String when = sync.lastSyncedAt == null
        ? context.tr('Not synced yet.')
        : context.tr('Last sync {time}', <String, String>{
            'time': formatShortDate(sync.lastSyncedAt!),
          });
    return '$pending\n\n$when';
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette c = context.palette;
    final SettingsStore settings = SettingsScope.of(context);

    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Material(
                  color: c.surfaceMuted,
                  borderRadius: BorderRadius.circular(11),
                  child: PressScale(
                      child: InkWell(
                    borderRadius: BorderRadius.circular(11),
                    onTap: () => Navigator.of(context).maybePop(),
                    child: SizedBox(
                      width: 38,
                      height: 38,
                      child: Icon(Icons.arrow_back_rounded,
                          size: 19, color: c.textSecondary),
                    ),
                  )),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ScreenIntro(
                    title: context.tr('Settings'),
                    subtitle: context
                        .tr('Manage your timber yard and app preferences'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            SectionHeader(title: context.tr('Timber Yard Details')),
            const SizedBox(height: 10),
            _SettingsGroup(
              children: <Widget>[
                _SettingsRow(
                  icon: Icons.storefront_outlined,
                  title: context.tr('Timber Yard Name'),
                  subtitle: context.tr('Edit timber yard name and details'),
                  value: settings.shopName,
                  onTap: () => _editShopName(context),
                ),
                _SettingsRow(
                  icon: Icons.currency_rupee_rounded,
                  title: context.tr('Rate per मन'),
                  subtitle: context.tr('Fills the amount from the size'),
                  value: inr(settings.ratePerMan),
                  onTap: () => _editRate(context),
                ),
              ],
            ),
            const SizedBox(height: 20),
            SectionHeader(title: context.tr('Data & Backup')),
            const SizedBox(height: 10),
            _SettingsGroup(
              children: <Widget>[
                _SettingsRow(
                  icon: Icons.cloud_outlined,
                  title: context.tr('Cloud Sync'),
                  subtitle: context.tr('Sync your records online'),
                  // Same words as the dot on home, so the two always agree.
                  value: SyncScope.maybeOf(context)?.statusLabel ??
                      context.tr('Not set up'),
                  onTap: () => _cloudSyncInfo(context),
                ),
                _SettingsRow(
                  icon: Icons.settings_backup_restore_rounded,
                  title: context.tr('Backup & Restore'),
                  subtitle: context.tr('Export or restore timber yard records'),
                  onTap: () => _backupSheet(context),
                ),
                _SettingsRow(
                  icon: Icons.file_download_outlined,
                  title: context.tr('Export Reports'),
                  subtitle: context.tr('Download customer and payment records'),
                  onTap: () => _exportReports(context),
                ),
              ],
            ),
            const SizedBox(height: 20),
            SectionHeader(title: context.tr('Preferences')),
            const SizedBox(height: 10),
            _SettingsGroup(
              children: <Widget>[
                _SettingsRow(
                  icon: Icons.translate_rounded,
                  title: context.tr('Language'),
                  subtitle: context.tr('English or Marathi'),
                  value: settings.lang == 'mr'
                      ? context.tr('Marathi')
                      : context.tr('English'),
                  onTap: () => _pickLanguage(context),
                ),
                _SettingsRow(
                  icon: Icons.calendar_month_outlined,
                  title: context.tr('Date Format'),
                  value: settings.dateStyle == 'dMy'
                      ? '02 Dec 2026'
                      : 'DD/MM/YYYY',
                  onTap: () => _pickDateStyle(context),
                ),
                _SettingsRow(
                  icon: Icons.event_repeat_rounded,
                  title: context.tr('Totals from'),
                  subtitle: context.tr('Which period the home totals count'),
                  value: settings.periodLabelText,
                  onTap: () => _pickPeriod(context),
                ),
                _SettingsRow(
                  icon: Icons.scale_outlined,
                  title: context.tr('Weight Unit'),
                  subtitle: context.tr('1 मन = 40 kg'),
                  value: settings.weightUnit == 'kg'
                      ? context.tr('Kilograms')
                      : context.tr('मन'),
                  onTap: () => _pickWeightUnit(context),
                ),
                _SettingsRow(
                  icon: Icons.notifications_none_rounded,
                  title: context.tr('Notifications'),
                  subtitle: context.tr('Backup and payment reminders'),
                  onTap: () =>
                      _comingSoon(context, context.tr('Notifications')),
                ),
              ],
            ),
            const SizedBox(height: 20),
            SectionHeader(title: context.tr('Payment reminders')),
            const SizedBox(height: 10),
            _SettingsGroup(
              children: <Widget>[
                _SettingsRow(
                  icon: Icons.notifications_active_outlined,
                  title: context.tr('Daily reminders'),
                  subtitle:
                      context.tr('One alert a day while money is pending'),
                  value: settings.remindersOn
                      ? context.tr('On')
                      : context.tr('Off'),
                  onTap: () => _toggleReminders(context),
                ),
                _SettingsRow(
                  icon: Icons.timer_outlined,
                  title: context.tr('Remind after'),
                  subtitle:
                      context.tr('Days after the lot before alerts start'),
                  value: context.tr('{days} days',
                      <String, String>{'days': '${settings.reminderDays}'}),
                  onTap: () => _pickReminderDays(context),
                ),
                _SettingsRow(
                  icon: Icons.schedule_rounded,
                  title: context.tr('Reminder time'),
                  subtitle: context.tr('When the daily alert arrives'),
                  value: settings.reminderTimeLabel,
                  onTap: () => _pickReminderTime(context),
                ),
              ],
            ),
            const SizedBox(height: 20),
            SectionHeader(title: context.tr('About')),
            const SizedBox(height: 10),
            _SettingsGroup(
              children: <Widget>[
                _SettingsRow(
                  icon: Icons.system_update_alt_rounded,
                  title: context.tr('Check for updates'),
                  subtitle:
                      context.tr('Download the newest build inside the app'),
                  onTap: () => _checkUpdates(context),
                ),
                const _VersionRow(),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _checkUpdates(BuildContext context) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final String current = await Updater.currentVersion();
    UpdateInfo? info;
    try {
      info = await Updater.check(ignoreThrottle: true);
    } catch (error) {
      messenger.showSnackBar(SnackBar(
        content: Text(context.tr('Could not reach the update server')),
      ));
      return;
    }
    if (info == null) {
      messenger.showSnackBar(SnackBar(
        content: Text(context.tr('You are on the newest build ({version})',
            <String, String>{'version': current})),
      ));
      return;
    }
    if (!context.mounted) return;
    await showUpdateDialog(context, info);
  }

  void _comingSoon(BuildContext context, String what) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 2),
          content: Text(context
              .tr('{what} is not built yet', <String, String>{'what': what})),
        ),
      );
  }
}

/// The build actually installed on this phone, read from the package, so it
/// can never drift from the release it came from.
class _VersionRow extends StatefulWidget {
  const _VersionRow();

  @override
  State<_VersionRow> createState() => _VersionRowState();
}

class _VersionRowState extends State<_VersionRow> {
  String _version = '';

  @override
  void initState() {
    super.initState();
    Updater.currentVersion().then((String value) {
      if (mounted) setState(() => _version = value);
    });
  }

  @override
  Widget build(BuildContext context) {
    return _SettingsRow(
      icon: Icons.info_outline_rounded,
      title: context.tr('About SUTAR'),
      subtitle: context.tr('App version and information'),
      value: _version.isEmpty ? null : 'v$_version',
      onTap: () {},
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final AppPalette c = context.palette;
    final List<Widget> rows = <Widget>[];
    for (int i = 0; i < children.length; i++) {
      if (i > 0) rows.add(Divider(color: c.divider, height: 1, thickness: 1));
      rows.add(children[i]);
    }
    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.border, width: 1.2),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: rows),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.icon,
    required this.title,
    this.subtitle,
    this.value,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final String? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette c = context.palette;
    return PressScale(
        child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 13, 12, 13),
        child: Row(
          children: <Widget>[
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: c.surfaceMuted,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: c.border, width: 1.1),
              ),
              child: Icon(icon, size: 19, color: c.textSecondary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(title,
                      style: AppText.bodyStrong.copyWith(fontSize: 14.5)),
                  if (subtitle != null) ...<Widget>[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      maxLines: 2,
                      style: AppText.caption
                          .copyWith(color: c.textSecondary, fontSize: 11.5),
                    ),
                  ],
                ],
              ),
            ),
            if (value != null) ...<Widget>[
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  value!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: AppText.caption.copyWith(
                    color: c.textTertiary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
            const SizedBox(width: 2),
            Icon(Icons.chevron_right_rounded, size: 18, color: c.textTertiary),
          ],
        ),
      ),
    ));
  }
}

class _ChoiceRow extends StatelessWidget {
  const _ChoiceRow(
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
      child: PressScale(
          child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  label,
                  style: AppText.bodyStrong.copyWith(
                    fontSize: 15,
                    color: selected ? c.blue : c.textPrimary,
                  ),
                ),
              ),
              if (selected) Icon(Icons.check_rounded, size: 18, color: c.blue),
            ],
          ),
        ),
      )),
    );
  }
}
