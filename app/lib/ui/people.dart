/// The customer and doctor forms, shared by New Sale and Customers.
library;

import 'package:flutter/material.dart';

import '../api/api.dart';
import 'package:phoebix_core/json.dart';
import 'state.dart';
import 'widgets.dart';

const customerFields = [
  FieldSpec('name', 'Name *'), FieldSpec('phone', 'Phone *'), FieldSpec('email', 'Email'), FieldSpec('address', 'Address'),
  FieldSpec('state', 'State'), FieldSpec('gstin', 'GSTIN'), FieldSpec('drugLicense', 'Drug licence no.'),
];

const doctorFields = [
  FieldSpec('name', "Doctor's name *"), FieldSpec('specialty', 'Specialty'), FieldSpec('phone', 'Phone'),
  FieldSpec('registration', 'Registration no.'),
];

/// Asks for a new customer; gives the one saved (null if cancelled). Other pages reload.
Future<Json?> addCustomer(BuildContext context) async {
  final app = AppScope.of(context, listen: false);
  Json? created;
  await showForm(context, title: 'Add customer', submitText: 'Save customer', fields: customerFields,
      onSubmit: (v) async => created = await app.api.record('customers.add', {'data': v}));
  final added = created;
  if (added == null || !context.mounted) return null;
  app.dataChanged();
  toast(context, '${added.str('name')} added to customers.');
  return added;
}

/// Asks for a new doctor; gives the one saved (null if cancelled). Other pages reload.
Future<Json?> addDoctor(BuildContext context) async {
  final app = AppScope.of(context, listen: false);
  Json? created;
  await showForm(context, title: 'Add doctor', submitText: 'Save doctor', fields: doctorFields,
      onSubmit: (v) async => created = await app.api.record('doctors.add', {'data': v}));
  final added = created;
  if (added == null || !context.mounted) return null;
  app.dataChanged();
  toast(context, 'Dr ${added.str('name')} added.');
  return added;
}
