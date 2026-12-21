import 'dart:io';

import 'package:flutter/material.dart';

import '../data/updater.dart';
import '../state/settings_scope.dart';
import '../theme/app_theme.dart';

/// Shows the new version and what changed, then downloads and installs it
/// inside the app.
Future<void> showUpdateDialog(BuildContext context, UpdateInfo info) async {
  await showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (BuildContext dialogContext) => _UpdateDialog(info: info),
  );
}

class _UpdateDialog extends StatefulWidget {
  const _UpdateDialog({required this.info});

  final UpdateInfo info;

  @override
  State<_UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<_UpdateDialog> {
  bool _downloading = false;
  double _progress = 0;
  String? _error;

  Future<void> _start() async {
    // Android only installs an APK from an app the user has allowed to do it,
    // and SUTAR cannot allow itself, so ask before spending the download.
    if (!await Updater.canInstall()) {
      if (!mounted) return;
      await _askForInstallPermission();
      return;
    }
    setState(() {
      _downloading = true;
      _error = null;
      _progress = 0;
    });
    try {
      final File file = await Updater.download(
        widget.info,
        onProgress: (double value) {
          if (mounted) setState(() => _progress = value);
        },
      );
      if (!mounted) return;
      final bool opened = await Updater.install(file);
      if (!mounted) return;
      setState(() {
        _downloading = false;
        if (!opened)
          _error = context.tr(
              'Android did not open the installer. Allow installs from SUTAR, then tap Update now again.');
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _error = context.tr(
            'Download failed: {error}', <String, String>{'error': '$error'});
      });
    }
  }

  /// Android's "Install unknown apps" screen, opened for this app. The switch
  /// on that screen is the user's to flip; nothing here can flip it for them.
  Future<void> _askForInstallPermission() async {
    final bool? open = await showDialog<bool>(
      context: context,
      builder: (BuildContext permissionContext) => AlertDialog(
        backgroundColor: context.palette.surface,
        title: Text(context.tr('Allow installs from SUTAR')),
        content: Text(
          context.tr(
              'Android will not let SUTAR install its own update until you allow it once. SUTAR cannot turn this on itself: open the next screen, switch on "Allow from this source", then come back and tap Update now.'),
          style: AppText.caption.copyWith(color: context.palette.textSecondary),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(permissionContext).pop(false),
            child: Text(context.tr('Not now')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(permissionContext).pop(true),
            style: FilledButton.styleFrom(
                backgroundColor: context.palette.blue,
                foregroundColor: Colors.white),
            child: Text(context.tr('Open settings')),
          ),
        ],
      ),
    );
    if (open == true) await Updater.openInstallSettings();
    if (!mounted) return;
    setState(() {
      _error = context.tr(
          'Switch on "Allow from this source", then tap Update now again.');
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette c = context.palette;
    return AlertDialog(
      backgroundColor: c.surface,
      title: Text(context.tr('Update to {version}',
          <String, String>{'version': widget.info.version})),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (widget.info.notes.isNotEmpty) ...<Widget>[
            Text(context.tr("What's new"), style: AppText.bodyStrong),
            const SizedBox(height: 6),
            Text(widget.info.notes,
                style: AppText.caption.copyWith(color: c.textSecondary)),
            const SizedBox(height: 12),
          ],
          Text(
            context.tr('{size} download, installs without leaving the app.',
                <String, String>{'size': widget.info.sizeLabel}),
            style: AppText.caption.copyWith(color: c.textTertiary),
          ),
          if (_downloading) ...<Widget>[
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: _progress == 0 ? null : _progress,
                minHeight: 7,
                backgroundColor: c.surfaceMuted,
                color: c.blue,
              ),
            ),
            const SizedBox(height: 6),
            Text('${(_progress * 100).round()}%',
                style: AppText.caption.copyWith(color: c.textSecondary)),
          ],
          if (_error != null) ...<Widget>[
            const SizedBox(height: 10),
            Text(_error!, style: AppText.caption.copyWith(color: c.red)),
          ],
        ],
      ),
      actions: <Widget>[
        TextButton(
          onPressed: _downloading ? null : () => Navigator.of(context).pop(),
          child: Text(context.tr('Later')),
        ),
        FilledButton(
          onPressed: _downloading ? null : _start,
          style: FilledButton.styleFrom(
              backgroundColor: c.blue, foregroundColor: Colors.white),
          child: Text(context.tr('Update now')),
        ),
      ],
    );
  }
}
