/// Building blocks every page uses: running a call with its error shown, notices, the form dialog, page frame.
library;

import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../api/api.dart';
import '../domain/text.dart';
import 'state.dart';
import 'theme.dart';

/// A short message at the bottom of the window. On wide screens it sits at the bottom left, like the desktop
/// app's status bar, so it never covers the bill's checkout buttons on the right.
void toast(BuildContext context, String message) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  final width = MediaQuery.sizeOf(context).width;
  final right = width - 252 - 440;
  messenger
    ?..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(message),
      duration: const Duration(seconds: 5),
      margin: isWide(context) && right > 16 ? EdgeInsets.fromLTRB(252, 0, right, 16) : null,
    ));
}

Future<void> showMessage(BuildContext context, String title, String message) => showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        scrollable: true,
        content: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 460), child: Text(message)),
        // Focused, so Enter or Space closes it straight away.
        actions: [FilledButton(autofocus: true, onPressed: () => Navigator.pop(context), child: const Text('OK'))],
      ),
    );

Future<bool> confirm(BuildContext context, String title, String message, {String action = 'Yes'}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        scrollable: true,
        content: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 460), child: Text(message)),
        actions: [
          // The safe choice has the focus: Enter alone never confirms by accident.
          TextButton(autofocus: true, onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(action)),
        ],
      ),
    ) ??
    false;

/// Runs [action]; an [ApiError] is shown to the user and gives null. A sign-in error signs the user out.
Future<T?> guard<T>(BuildContext context, Future<T> Function() action) async {
  try {
    return await action();
  } on ApiError catch (error) {
    if (!context.mounted) return null;
    final state = AppScope.of(context, listen: false);
    if (state.unpaired(error)) return null;
    if (error.needsLicence && !state.isRemote) {
      state.licenceLost(error.message);
      return null;
    }
    if (error.needsSignIn) {
      await state.signOut();
      return null;
    }
    await showMessage(context, 'Phoebix', error.message);
    return null;
  }
}

/// Asks where to save [text] as a CSV file (Excel opens it; the byte-order mark keeps ₹ readable there).
Future<void> saveCsv(BuildContext context, String fileName, String text) =>
    saveBytes(context, fileName, [0xEF, 0xBB, 0xBF, ...utf8.encode(text)], mimeType: 'text/csv');

/// Asks where to save [bytes] (a CSV, a prescription) and says where it went.
Future<void> saveBytes(BuildContext context, String fileName, List<int> bytes,
    {String mimeType = 'application/octet-stream'}) async {
  final Uri? saved;
  try {
    saved = await FilePicker.saveFile(fileName: fileName, bytes: Uint8List.fromList(bytes), mimeType: mimeType,
        dialogTitle: 'Save $fileName');
  } on Exception catch (error) {
    if (context.mounted) await showMessage(context, 'Phoebix', 'Could not save the file: $error');
    return;
  }
  if (saved != null && context.mounted) {
    toast(context, 'Saved ${saved.scheme == 'file' ? saved.toFilePath() : fileName}');
  }
}

// ---- form dialog -----------------------------------------------------------------------------------------

enum FieldKind { text, password, choice, date, readonly, multiline }

class FieldSpec {
  const FieldSpec(this.key, this.label, {this.kind = FieldKind.text, this.options = const [], this.initial = '',
      this.hint, this.futureOnly = false, this.optionLabels = const {}});

  final String key;
  final String label;
  final FieldKind kind;
  final List<String> options;

  /// Choices only: words to show for stored values ('percent' → '% off the bill'); the value is still what is sent.
  final Map<String, String> optionLabels;
  final String initial;
  final String? hint;

  /// Dates only: the calendar starts at today (expiry dates).
  final bool futureOnly;
}

/// A modal form. [onSubmit] runs the call; an [ApiError] from it is shown inside the dialog, which stays open
/// so the user can correct the input. Returns the submitted values, or null when cancelled.
Future<Map<String, String>?> showForm(BuildContext context, {required String title, required List<FieldSpec> fields,
    required Future<void> Function(Map<String, String> values) onSubmit, String submitText = 'Save', String? note}) =>
    showDialog<Map<String, String>>(context: context, builder: (_) => _FormDialog(title, fields, onSubmit, submitText, note));

class _FormDialog extends StatefulWidget {
  const _FormDialog(this.title, this.fields, this.onSubmit, this.submitText, this.note);

  final String title;
  final List<FieldSpec> fields;
  final Future<void> Function(Map<String, String>) onSubmit;
  final String submitText;
  final String? note;

  @override
  State<_FormDialog> createState() => _FormDialogState();
}

class _FormDialogState extends State<_FormDialog> {
  late final Map<String, TextEditingController> _text = {
    for (final f in widget.fields) f.key: TextEditingController(text: f.initial),
  };
  late final Map<String, FocusNode> _focus = {for (final f in widget.fields) f.key: FocusNode()};
  String? _error;

  /// The field the error is about, when its message names one: the error shows under it and it gets the focus.
  String? _errorField;

  /// Password fields shown as plain text (their eye button).
  final _revealed = <String>{};
  var _busy = false;

  @override
  void dispose() {
    for (final c in _text.values) {
      c.dispose();
    }
    for (final f in _focus.values) {
      f.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final values = {for (final e in _text.entries) e.key: e.value.text.trim()};
    setState(() {
      _busy = true;
      _error = null;
      _errorField = null;
    });
    try {
      await widget.onSubmit(values);
      if (mounted) Navigator.pop(context, values);
    } on ApiError catch (error) {
      if (!mounted) return;
      final field = fieldNamedIn(error.message, widget.fields);
      setState(() {
        _error = error.message;
        _errorField = field;
      });
      if (field != null) _focus[field]!.requestFocus();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _field(FieldSpec f, {required bool first}) {
    final controller = _text[f.key]!;
    final error = f.key == _errorField ? _error : null;
    switch (f.kind) {
      case FieldKind.choice:
        return DropdownButtonFormField<String>(
          focusNode: _focus[f.key],
          initialValue: f.options.contains(controller.text) ? controller.text : null,
          decoration: InputDecoration(labelText: f.label, errorText: error, errorMaxLines: 3),
          items: [for (final o in f.options) DropdownMenuItem(value: o, child: Text(f.optionLabels[o] ?? o))],
          onChanged: (value) => controller.text = value ?? '',
        );
      case FieldKind.date:
        return DateField(controller: controller, label: f.label, futureOnly: f.futureOnly, autofocus: first,
            focusNode: _focus[f.key], errorText: error, onSubmitted: _submit);
      default:
        return TextField(
          controller: controller,
          focusNode: _focus[f.key],
          autofocus: first,
          readOnly: f.kind == FieldKind.readonly,
          // Read-only values are read (screen readers still find them) but not a Tab stop.
          canRequestFocus: f.kind != FieldKind.readonly,
          obscureText: f.kind == FieldKind.password && !_revealed.contains(f.key),
          maxLines: f.kind == FieldKind.multiline ? 3 : 1,
          decoration: InputDecoration(labelText: f.label, hintText: f.hint, errorText: error, errorMaxLines: 3,
              // A temporary password is read out to its user: it can be shown to check it.
              suffixIcon: f.kind != FieldKind.password
                  ? null
                  : IconButton(
                      icon: Icon(_revealed.contains(f.key) ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                      tooltip: _revealed.contains(f.key) ? 'Hide password' : 'Show password',
                      onPressed: () => setState(() =>
                          _revealed.contains(f.key) ? _revealed.remove(f.key) : _revealed.add(f.key)),
                    )),
          onSubmitted: (_) => _submit(),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final twoColumns = widget.fields.length > 9 && isWide(context);
    // The first field that can be typed in gets the focus.
    final first = widget.fields.indexWhere((f) => f.kind != FieldKind.readonly);
    final fields = [
      for (var i = 0; i < widget.fields.length; i++) _field(widget.fields[i], first: i == first),
    ];
    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.enter, control: true): _submit},
      child: AlertDialog(
        title: Text(widget.title),
        scrollable: true,
        content: SizedBox(
          width: twoColumns ? 760 : 420,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // An error no field is named in goes first, where the buttons never cover it.
              if (_error != null && _errorField == null)
                Padding(padding: const EdgeInsets.only(bottom: 10), child: ErrorNote(_error!)),
              if (widget.note != null) Padding(padding: const EdgeInsets.only(bottom: 8),
                  child: Text(widget.note!, style: TextStyles.muted)),
              Wrap(
                spacing: 16,
                runSpacing: 12,
                children: [for (final f in fields) SizedBox(width: twoColumns ? 372 : 420, child: f)],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(onPressed: _busy ? null : _submit, child: Text(widget.submitText)),
        ],
      ),
    );
  }
}

/// A date typed as YYYY-MM-DD, or picked from a calendar.
class DateField extends StatelessWidget {
  const DateField({required this.controller, required this.label, this.futureOnly = false, this.autofocus = false,
      this.onSubmitted, this.onChanged, this.onPicked, this.focusNode, this.errorText, super.key});

  final TextEditingController controller;
  final String label;
  final FocusNode? focusNode;
  final String? errorText;
  final bool futureOnly;
  final bool autofocus;
  final VoidCallback? onSubmitted;
  final VoidCallback? onChanged;

  /// After a date is chosen from the calendar (defaults to [onChanged]).
  final VoidCallback? onPicked;

  Future<void> _pick(BuildContext context) async {
    final now = DateTime.now();
    final first = futureOnly ? DateTime(now.year, now.month, now.day) : DateTime(2000);
    var initial = parseIsoDate(controller.text) ?? now;
    if (initial.isBefore(first)) initial = first;
    final picked = await showDatePicker(context: context, initialDate: initial, firstDate: first,
        lastDate: DateTime(now.year + 15));
    if (picked != null) {
      controller.text = isoDate(picked);
      (onPicked ?? onChanged)?.call();
    }
  }

  @override
  Widget build(BuildContext context) => TextField(
        controller: controller,
        focusNode: focusNode,
        autofocus: autofocus,
        decoration: InputDecoration(labelText: label, hintText: 'YYYY-MM-DD', errorText: errorText, errorMaxLines: 3,
            suffixIcon: IconButton(icon: const Icon(Icons.calendar_today_outlined, size: 18), tooltip: 'Pick a date',
                onPressed: () => _pick(context))),
        onChanged: (_) => onChanged?.call(),
        onSubmitted: (_) => onSubmitted?.call(),
      );
}

/// An error message for a form: announced to screen readers as soon as it shows.
class ErrorNote extends StatelessWidget {
  const ErrorNote(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) => Semantics(
        liveRegion: true,
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.error_outline, color: Palette.bad, size: 18),
          const SizedBox(width: 6),
          Expanded(child: Text(message, style: TextStyles.error)),
        ]),
      );
}

/// The key of the field [message] is about, when it names one of [fields] by its label ('Enter a valid phone
/// number…' → the Phone field); the longest matching label wins, so 'Sale price' beats 'Price'.
String? fieldNamedIn(String message, List<FieldSpec> fields) {
  final text = message.toLowerCase();
  String? best;
  var bestLength = 0;
  for (final f in fields) {
    final name = f.label.replaceAll(RegExp(r'\(.*?\)|[*₹%]'), '').trim().toLowerCase();
    if (name.length > bestLength && text.contains(name)) {
      best = f.key;
      bestLength = name.length;
    }
  }
  return best;
}

// ---- page frame --------------------------------------------------------------------------------------------

class PageAction {
  const PageAction(this.label, this.onPressed, {this.primary = false, this.icon});

  final String label;
  final VoidCallback? onPressed;
  final bool primary;
  final IconData? icon;
}

/// Title, optional subtitle and actions above a page's body. On a phone the actions wrap under the title.
class PageFrame extends StatelessWidget {
  const PageFrame({required this.title, required this.child, this.subtitle, this.actions = const [], this.scroll = false,
      super.key});

  final String title;
  final String? subtitle;
  final List<PageAction> actions;
  final Widget child;

  /// Scroll the whole page (pages made of cards); tables scroll themselves instead.
  final bool scroll;

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    final buttons = [
      for (final a in actions)
        a.primary
            ? FilledButton.icon(onPressed: a.onPressed, icon: Icon(a.icon ?? Icons.add, size: 18), label: Text(a.label))
            : OutlinedButton.icon(onPressed: a.onPressed, icon: Icon(a.icon ?? Icons.chevron_right, size: 18),
                label: Text(a.label)),
    ];
    final header = Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      runSpacing: 10,
      children: [
        Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          if (wide) Text(title, style: TextStyles.h1),
          if (subtitle != null) Text(subtitle!, style: TextStyles.muted),
        ]),
        if (buttons.isNotEmpty) Wrap(spacing: 8, runSpacing: 8, children: buttons),
      ],
    );
    final compact = isCompact(context);
    final padding = wide
        ? const EdgeInsets.fromLTRB(28, 22, 28, 16)
        : compact
            ? const EdgeInsets.fromLTRB(10, 8, 10, 8)
            : const EdgeInsets.fromLTRB(12, 12, 12, 12);
    final gap = SizedBox(height: compact ? 8 : 16);
    if (scroll) {
      return SingleChildScrollView(padding: padding,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [header, gap, child]));
    }
    return Padding(
      padding: padding,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        header,
        gap,
        Expanded(child: child),
      ]),
    );
  }
}

/// A white card with an optional heading.
class Panel extends StatelessWidget {
  const Panel({required this.child, this.title, this.trailing, this.padding, super.key});

  final String? title;
  final Widget? trailing;
  final Widget child;

  /// 16 all round by default; 10 in the compact (phone) theme.
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: padding ?? EdgeInsets.all(isCompact(context) ? 10 : 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
            if (title != null)
              Padding(padding: EdgeInsets.only(bottom: isCompact(context) ? 6 : 10), child: Row(children: [
                Expanded(child: Text(title!, style: TextStyles.h2)),
                ?trailing,
              ])),
            Flexible(child: child),
          ]),
        ),
      );
}

/// A row that says there is nothing to show.
class EmptyNote extends StatelessWidget {
  const EmptyNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) =>
      Padding(padding: EdgeInsets.symmetric(vertical: isCompact(context) ? 10 : 18),
          child: Center(child: Text(text, style: TextStyles.muted)));
}

/// Loads [load] on first build and whenever [AppState.dataVersion] changes; shows [builder] with the data.
class Loader<T> extends StatefulWidget {
  const Loader({required this.load, required this.builder, this.reloadKey, super.key});

  final Future<T> Function() load;
  final Widget Function(BuildContext context, T data, VoidCallback reload) builder;

  /// Reload when this changes too (a chosen date range, a filter).
  final Object? reloadKey;

  @override
  State<Loader<T>> createState() => _LoaderState<T>();
}

class _LoaderState<T> extends State<Loader<T>> {
  T? _data;
  Object? _error;
  int? _version;
  Object? _key;
  var _loading = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final version = AppScope.of(context).dataVersion;
    if (version != _version) {
      _version = version;
      _reload();
    }
  }

  @override
  void didUpdateWidget(Loader<T> old) {
    super.didUpdateWidget(old);
    if (widget.reloadKey != _key) _reload();
  }

  Future<void> _reload() async {
    _key = widget.reloadKey;
    if (_loading) return;
    _loading = true;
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
      final state = AppScope.of(context, listen: false);
      if (state.unpaired(error)) return;
      if (error.needsSignIn) {
        await state.signOut();
        return;
      }
      setState(() => _error = error);
    } finally {
      _loading = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    if (data != null) return widget.builder(context, data, _reload);
    if (_error != null) {
      return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('$_error', style: TextStyles.error),
        const SizedBox(height: 8),
        OutlinedButton(onPressed: _reload, child: const Text('Try again')),
      ]));
    }
    return const Center(child: CircularProgressIndicator());
  }
}

/// A field to type in and choose from a list (customer, doctor, distributor, product), as wide as its space.
/// Enter takes the highlighted choice and moves on to the next field. Its arrow button is labelled for screen
/// readers and left out of Tab: the field already opens the list.
class PickerField<T> extends StatefulWidget {
  const PickerField({required this.label, required this.entries, required this.onSelected, this.initialSelection,
      this.controller, this.focusNode, this.menuHeight = 300, super.key});

  final String label;
  final List<DropdownMenuEntry<T>> entries;
  final ValueChanged<T?> onSelected;
  final T? initialSelection;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final double menuHeight;

  @override
  State<PickerField<T>> createState() => _PickerFieldState<T>();
}

class _PickerFieldState<T> extends State<PickerField<T>> {
  final _arrow = FocusNode(skipTraversal: true, debugLabel: 'list arrow');

  @override
  void dispose() {
    _arrow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) => DropdownMenu<T>(
          width: box.maxWidth,
          label: Text(widget.label),
          controller: widget.controller,
          focusNode: widget.focusNode,
          initialSelection: widget.initialSelection,
          enableFilter: true,
          requestFocusOnTap: true,
          menuHeight: widget.menuHeight,
          // 'next', not the default 'done': choosing with Enter would otherwise leave nothing focused.
          textInputAction: TextInputAction.next,
          trailingIconFocusNode: _arrow,
          trailingIcon: Icon(Icons.arrow_drop_down, semanticLabel: 'Show ${widget.label.replaceAll(' *', '')} list'),
          selectedTrailingIcon: const Icon(Icons.arrow_drop_up, semanticLabel: 'Hide list'),
          dropdownMenuEntries: widget.entries,
          onSelected: widget.onSelected,
        ),
      );
}
