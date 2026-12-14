/// Building blocks every Phoebix screen uses: notices, saving files, the page frame, panels, date and picker fields.
/// They know nothing of an app's state or API: an app adds its own error handling and loading on top.
library;

import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phoebix_core/text.dart';

import 'theme.dart';
import 'words.dart';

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
        actions: [FilledButton(autofocus: true, onPressed: () => Navigator.pop(context),
            child: Text(MaterialLocalizations.of(context).okButtonLabel))],
      ),
    );

Future<bool> confirm(BuildContext context, String title, String message, {String? action}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        scrollable: true,
        content: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 460), child: Text(message)),
        actions: [
          // The safe choice has the focus: Enter alone never confirms by accident.
          TextButton(autofocus: true, onPressed: () => Navigator.pop(context, false),
              child: Text(MaterialLocalizations.of(context).cancelButtonLabel)),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(action ?? context.kit.yes)),
        ],
      ),
    ) ??
    false;


/// Asks where to save [text] as a CSV file (Excel opens it; the byte-order mark keeps ₹ readable there).
Future<void> saveCsv(BuildContext context, String fileName, String text) =>
    saveBytes(context, fileName, [0xEF, 0xBB, 0xBF, ...utf8.encode(text)], mimeType: 'text/csv');

/// Asks where to save [bytes] (a CSV, a prescription) and says where it went.
Future<void> saveBytes(BuildContext context, String fileName, List<int> bytes,
    {String mimeType = 'application/octet-stream'}) async {
  final Uri? saved;
  try {
    saved = await FilePicker.saveFile(fileName: fileName, bytes: Uint8List.fromList(bytes), mimeType: mimeType,
        dialogTitle: context.kit.saveFile(fileName));
  } on Exception catch (error) {
    if (context.mounted) await showMessage(context, 'Phoebix', context.kit.couldNotSaveTheFile(error));
    return;
  }
  if (saved != null && context.mounted) {
    toast(context, context.kit.savedFile(saved.scheme == 'file' ? saved.toFilePath() : fileName));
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
            suffixIcon: IconButton(icon: const Icon(Icons.calendar_today_outlined, size: 18), tooltip: context.kit.pickADate,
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
          trailingIcon: Icon(Icons.arrow_drop_down, semanticLabel: context.kit.showList(widget.label.replaceAll(' *', ''))),
          selectedTrailingIcon: Icon(Icons.arrow_drop_up, semanticLabel: context.kit.hideList),
          dropdownMenuEntries: widget.entries,
          onSelected: widget.onSelected,
        ),
      );
}