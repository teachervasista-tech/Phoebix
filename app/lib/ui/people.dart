/// The customer and doctor forms, shared by New Sale and Customers.
library;

import 'package:flutter/material.dart';

import '../api/api.dart';
import 'package:phoebix_core/json.dart';
import 'package:phoebix_core/reminders.dart';
import 'state.dart';
import 'widgets.dart';

/// The customer form, filled from [c] when editing.
List<FieldSpec> customerFields([Json? c]) => [
  for (final (key, label) in const [('name', 'Name *'), ('phone', 'Phone *'), ('email', 'Email'), ('address', 'Address'),
    ('state', 'State'), ('gstin', 'GSTIN'), ('drugLicense', 'Drug licence no.')])
    FieldSpec(key, label, initial: key == 'email' && c?.str('email') == '—' ? '' : c?.str(key) ?? ''),
  // Only with the customer's agreement: reminders go to their WhatsApp.
  FieldSpec('whatsappOptIn', 'Refill reminders on WhatsApp (customer agreed)', kind: FieldKind.choice,
      options: const ['No', 'Yes'], initial: c?.flag('whatsappOptIn') ?? false ? 'Yes' : 'No'),
  FieldSpec('language', 'Reminder language', kind: FieldKind.choice, options: reminderLanguages.keys.toList(),
      optionLabels: reminderLanguages, initial: c?.str('language', 'en') ?? 'en'),
];

/// The doctor form, filled from [d] when editing. Registration and address go in the Schedule H1 and X registers.
List<FieldSpec> doctorFields([Json? d]) => [
  for (final (key, label) in const [('name', "Doctor's name *"), ('specialty', 'Specialty'), ('phone', 'Phone'),
    ('registration', 'Registration no. (needed for Schedule H1/X)'), ('address', 'Clinic address (needed for Schedule H1/X)')])
    FieldSpec(key, label, initial: d?.str(key) ?? ''),
];

/// Asks for a new customer; gives the one saved (null if cancelled). Other pages reload.
Future<Json?> addCustomer(BuildContext context) => _save(context, title: 'Add customer', submit: 'Save customer',
    fields: customerFields(), method: 'customers.add', done: (c) => '${c.str('name')} added to customers.');

/// Corrects [customer]'s details; gives the record saved (null if cancelled).
Future<Json?> editCustomer(BuildContext context, Json customer) => _save(context, title: 'Edit customer',
    submit: 'Save changes', fields: customerFields(customer), method: 'customers.update',
    args: {'customerId': customer.str('id')}, done: (c) => '${c.str('name')} saved.');

/// Asks for a new doctor; gives the one saved (null if cancelled). Other pages reload.
Future<Json?> addDoctor(BuildContext context) => _save(context, title: 'Add doctor', submit: 'Save doctor',
    fields: doctorFields(), method: 'doctors.add', done: (d) => 'Dr ${d.str('name')} added.');

/// Corrects [doctor]'s details; gives the record saved (null if cancelled).
Future<Json?> editDoctor(BuildContext context, Json doctor) => _save(context, title: 'Edit doctor',
    submit: 'Save changes', fields: doctorFields(doctor), method: 'doctors.update',
    args: {'doctorId': doctor.str('id')}, done: (d) => 'Dr ${d.str('name')} saved.');

Future<Json?> _save(BuildContext context, {required String title, required String submit,
    required List<FieldSpec> fields, required String method, Json args = const {},
    required String Function(Json saved) done}) async {
  final app = AppScope.of(context, listen: false);
  Json? saved;
  await showForm(context, title: title, submitText: submit, fields: fields,
      onSubmit: (v) async => saved = await app.api.record(method, {...args, 'data': v}));
  final result = saved;
  if (result == null || !context.mounted) return null;
  app.dataChanged();
  toast(context, done(result));
  return result;
}
