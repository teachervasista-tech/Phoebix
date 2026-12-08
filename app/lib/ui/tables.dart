/// Saving what a table shows as CSV, through the app's API. The table, date-range bar and stat tiles come from
/// phoebix_ui_kit.
library;

import 'package:flutter/material.dart';
import 'package:phoebix_ui_kit/tables.dart';

import '../api/api.dart';
import 'state.dart';
import 'widgets.dart';

export 'package:phoebix_ui_kit/tables.dart';

/// Saves [rows] under [columns]' headings as a CSV file.
Future<void> exportRows(BuildContext context, String fileName, List<Col> columns, List<Cells> rows) async {
  final api = AppScope.of(context, listen: false).api;
  final text = await guard(context, () => api.call('reports.rowsCsv', {
        'headers': [for (final c in columns) c.heading],
        'rows': [for (final r in rows) r.cells],
      }));
  if (text is String && context.mounted) await saveCsv(context, fileName, text);
}

/// The message of an [ApiError], or null when [call] succeeds.
Future<String?> errorOf(Future<Object?> Function() call) async {
  try {
    await call();
    return null;
  } on ApiError catch (error) {
    return error.message;
  }
}
