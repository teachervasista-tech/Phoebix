/// Building blocks that need the app's state or API: running a call with its error shown, the form dialog, and
/// loading a page's data. The plain ones (page frame, panels, notices, fields) come from phoebix_ui_kit.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phoebix_ui_kit/theme.dart';
import 'package:phoebix_ui_kit/widgets.dart';

import '../api/api.dart';
import 'state.dart';
import 'words.dart';

export 'package:phoebix_ui_kit/widgets.dart';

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
    await showMessage(context, 'Phoebix', shownError(context, error.message));
    return null;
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
    required Future<void> Function(Map<String, String> values) onSubmit, String? submitText, String? note}) =>
    showDialog<Map<String, String>>(context: context,
        builder: (_) => _FormDialog(title, fields, onSubmit, submitText ?? context.l.save, note));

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
        _error = shownError(context, error.message);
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
                      tooltip: _revealed.contains(f.key) ? context.l.hidePassword : context.l.showPassword,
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
          TextButton(onPressed: () => Navigator.pop(context), child: Text(context.l.cancel)),
          FilledButton(onPressed: _busy ? null : _submit, child: Text(widget.submitText)),
        ],
      ),
    );
  }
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
        OutlinedButton(onPressed: _reload, child: Text(context.l.tryAgain)),
      ]));
    }
    return const Center(child: CircularProgressIndicator());
  }
}
