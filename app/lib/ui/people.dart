/// The customer and doctor forms, shared by New Sale and Customers.
library;

import 'package:flutter/material.dart';

import '../api/api.dart';
import 'package:phoebix_core/json.dart';
import 'package:phoebix_core/reminders.dart';
import 'state.dart';
import 'widgets.dart';
import 'words.dart';

/// The customer form, filled from [c] when editing.
List<FieldSpec> customerFields(BuildContext context, [Json? c]) => [
  for (final (key, label) in [('name', context.l.nameRequired), ('phone', context.l.phoneRequired),
    ('email', context.l.email), ('address', context.l.address), ('state', context.l.state), ('gstin', context.l.gstin),
    ('drugLicense', context.l.drugLicenceNo)])
    FieldSpec(key, label, initial: key == 'email' && c?.str('email') == '—' ? '' : c?.str(key) ?? ''),
  // Only with the customer's agreement: reminders go to their WhatsApp.
  FieldSpec('whatsappOptIn', context.l.refillRemindersOnWhatsappCustomerAgreed, kind: FieldKind.choice,
      options: const ['No', 'Yes'], optionLabels: {'No': context.l.no, 'Yes': context.l.yes},
      initial: c?.flag('whatsappOptIn') ?? false ? 'Yes' : 'No'),
  FieldSpec('language', context.l.reminderLanguage, kind: FieldKind.choice, options: reminderLanguages.keys.toList(),
      optionLabels: reminderLanguages, initial: c?.str('language', 'en') ?? 'en'),
];

/// The doctor form, filled from [d] when editing. Registration and address go in the Schedule H1 and X registers.
List<FieldSpec> doctorFields(BuildContext context, [Json? d]) => [
  for (final (key, label) in [('name', context.l.doctorSName), ('specialty', context.l.specialty), ('phone', context.l.phone),
    ('registration', context.l.registrationNoNeededForScheduleH1), ('address', context.l.clinicAddressNeededForScheduleH1)])
    FieldSpec(key, label, initial: d?.str(key) ?? ''),
];

/// Asks for a new customer; gives the one saved (null if cancelled). Other pages reload.
Future<Json?> addCustomer(BuildContext context) => _save(context, title: context.l.addCustomer, submit: context.l.saveCustomer,
    fields: customerFields(context), method: 'customers.add', done: (c) => context.l.addedToCustomers(c.str('name')));

/// Corrects [customer]'s details; gives the record saved (null if cancelled).
Future<Json?> editCustomer(BuildContext context, Json customer) => _save(context, title: context.l.editCustomer,
    submit: context.l.saveChanges, fields: customerFields(context, customer), method: 'customers.update',
    args: {'customerId': customer.str('id')}, done: (c) => context.l.saved(c.str('name')));

/// Asks for a new doctor; gives the one saved (null if cancelled). Other pages reload.
Future<Json?> addDoctor(BuildContext context) => _save(context, title: context.l.addDoctor, submit: context.l.saveDoctor,
    fields: doctorFields(context), method: 'doctors.add', done: (d) => context.l.drAdded(d.str('name')));

/// Corrects [doctor]'s details; gives the record saved (null if cancelled).
Future<Json?> editDoctor(BuildContext context, Json doctor) => _save(context, title: context.l.editDoctor,
    submit: context.l.saveChanges, fields: doctorFields(context, doctor), method: 'doctors.update',
    args: {'doctorId': doctor.str('id')}, done: (d) => context.l.drSaved(d.str('name')));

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
