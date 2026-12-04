import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_controller.dart';
import '../l10n/strings.dart';
import '../update/update_service.dart';
import 'theme.dart';

/// Tells the person a newer version of the app is ready. If the newest release sets a minimum build that this phone is below,
/// the person must update before carrying on. Checks when the home screen opens and every few hours after.
class UpdateBanner extends StatefulWidget {
  const UpdateBanner({super.key, required this.controller});
  final AppController controller;
  @override
  State<UpdateBanner> createState() => _UpdateBannerState();
}

class _UpdateBannerState extends State<UpdateBanner> {
  AppUpdate _u = AppUpdate.none;
  bool _later = false, _dialogOpen = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _check();
    _timer = Timer.periodic(const Duration(hours: 6), (_) => _check());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _check() async {
    final svc = widget.controller.updateService();
    if (svc == null) return;
    final u = await svc.check();
    if (!mounted) return;
    setState(() => _u = u);
    if (u.mustUpdate && !_dialogOpen) _requireUpdate(u);
  }

  Future<void> _download(AppUpdate u) async {
    var ok = false;
    try {
      ok = u.url.isNotEmpty && await launchUrl(Uri.parse(u.url), mode: LaunchMode.externalApplication);
    } catch (_) {
      ok = false;
    }
    if (!ok && mounted) {
      await Clipboard.setData(ClipboardData(text: u.url));
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('Could not open the download. The link was copied: paste it in your browser.'))));
    }
  }

  Future<void> _requireUpdate(AppUpdate u) async {
    _dialogOpen = true;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => PopScope(
        canPop: false,
        child: AlertDialog(
          title: Text(tr('Update needed')),
          content: Text('${tr('This version of TIM-POS is too old to carry on. Please install version')} ${u.version}. ${tr('Your sales and data are safe. Do not uninstall the app: install the new one over it.')}${u.notes.isEmpty ? '' : '\n\n${u.notes}'}'),
          actions: [FilledButton(onPressed: () => _download(u), child: Text(tr('Update now')))],
        ),
      ),
    );
    _dialogOpen = false;
  }

  @override
  Widget build(BuildContext context) {
    if (!_u.available || _later) return const SizedBox.shrink();
    return Card(
      color: Brand.teal.withAlpha(30),
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.system_update, color: Brand.teal),
            const SizedBox(width: 10),
            Expanded(child: Text('${tr('New version available')}: ${_u.version}', style: const TextStyle(fontWeight: FontWeight.w800))),
          ]),
          if (_u.notes.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(_u.notes)),
          const SizedBox(height: 6),
          Text(tr('Your sales and data stay safe. Install the new version over this one. Do not uninstall.'), style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor)),
          const SizedBox(height: 8),
          Row(children: [
            FilledButton(onPressed: () => _download(_u), child: Text(tr('Update now'))),
            const SizedBox(width: 8),
            TextButton(onPressed: () => setState(() => _later = true), child: Text(tr('Later'))),
          ]),
        ]),
      ),
    );
  }
}
