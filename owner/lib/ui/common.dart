/// Pieces every owner page uses: loading an answer from the head office, and saying how fresh a branch's figures
/// are.
library;

import 'package:flutter/material.dart';
import 'package:phoebix_core/json.dart';
import 'package:phoebix_ui_kit/theme.dart';
import 'package:phoebix_ui_kit/widgets.dart';

import '../api.dart';
import '../state.dart';
import 'words.dart';

/// A branch whose last push is older than this is shown as behind: its PC is off or offline.
const staleAfter = Duration(hours: 3);

/// How long ago [lastPushAt] was, as of the server's [now]: 'just now', '12 min ago', '3 h ago', '2 days ago', or
/// 'never' before the first push, in the language of [words] (English without them). Both times are the server's,
/// so the phone's clock does not matter.
String freshness(String now, Object? lastPushAt, [L? words]) {
  final l = words ?? lookupL(const Locale('en'));
  final at = DateTime.tryParse('${lastPushAt ?? ''}');
  final current = DateTime.tryParse(now);
  if (at == null || current == null) return l.never;
  final ago = current.difference(at);
  if (ago.inMinutes < 2) return l.justNow;
  if (ago.inHours < 1) return l.minutesAgo(ago.inMinutes);
  if (ago.inDays < 1) return l.hoursAgo(ago.inHours);
  return l.daysAgo(ago.inDays);
}

/// Whether a branch's figures are behind (see [staleAfter]).
bool isStale(String now, Object? lastPushAt) {
  final at = DateTime.tryParse('${lastPushAt ?? ''}');
  final current = DateTime.tryParse(now);
  return at == null || current == null || current.difference(at) > staleAfter;
}

/// Loads an answer and builds from it; shows the error with a retry, and goes back to signing in when the
/// sign-in has ended. Loads again when [reloadKey] changes.
class Loader extends StatefulWidget {
  const Loader({required this.load, required this.builder, this.reloadKey, super.key});

  final Future<Json> Function() load;
  final Widget Function(BuildContext context, Json data, VoidCallback reload) builder;
  final Object? reloadKey;

  @override
  State<Loader> createState() => _LoaderState();
}

class _LoaderState extends State<Loader> {
  Json? _data;
  ApiError? _error;
  var _loading = false;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void didUpdateWidget(Loader old) {
    super.didUpdateWidget(old);
    if (old.reloadKey != widget.reloadKey) _reload();
  }

  Future<void> _reload() async {
    if (_loading) return;
    _loading = true;
    // The first load (from initState) shows a spinner without a rebuild; later ones show a bar over the figures.
    if (_data != null) setState(() {});
    try {
      final data = await widget.load();
      if (mounted) {
        setState(() {
          _data = data;
          _error = null;
        });
      }
    } on ApiError catch (error) {
      if (!mounted) return;
      if (error.needsSignIn) {
        await OwnerScope.of(context, listen: false).sessionEnded();
        return;
      }
      setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    if (data == null) {
      if (_error == null) return const Center(child: CircularProgressIndicator());
      return Center(child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ErrorNote(shownError(context, _error!.message)),
          gap(context, 12),
          OutlinedButton.icon(onPressed: _reload, icon: const Icon(Icons.refresh), label: Text(context.l.tryAgain)),
        ]),
      ));
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (_loading) const LinearProgressIndicator(minHeight: 2),
      if (_error != null)
        Material(color: Palette.greenLight, child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Text(context.l.showingTheLastFigures(shownError(context, _error!.message)), style: TextStyles.error),
        )),
      Expanded(child: widget.builder(context, data, _reload)),
    ]);
  }
}

/// A list row with an icon, for alerts and bills.
class Line extends StatelessWidget {
  const Line({required this.title, this.subtitle, this.trailing, this.icon, this.onTap, super.key});

  final String title;
  final String? subtitle;
  final String? trailing;
  final IconData? icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => ListTile(
        dense: true,
        contentPadding: EdgeInsets.zero,
        leading: icon == null ? null : Icon(icon, color: Palette.coral, size: 20),
        title: Text(title),
        subtitle: subtitle == null ? null : Text(subtitle!),
        trailing: trailing == null ? null : Text(trailing!, style: TextStyles.muted),
        onTap: onTap,
      );
}
