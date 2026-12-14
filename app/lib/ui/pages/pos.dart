/// New Sale: several bills in tabs, product picker with scanning, cart with per-line discounts and batches,
/// customer, doctor, prescription, offers and points, payment (cash, credit, PhonePe) and checkout.
///
/// The cart is planned here with the domain rules (which batches, how many free units), exactly as the
/// desktop app did; the server prices and checks every line again at checkout.
library;

import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../api/api.dart';
import 'package:phoebix_core/json.dart';
import 'package:phoebix_core/models.dart';
import 'package:phoebix_core/money.dart';
import 'package:phoebix_core/rules.dart' as rules;
import 'package:phoebix_core/text.dart';
import '../invoice.dart';
import '../medicine.dart';
import '../people.dart';
import '../scan.dart';
import '../state.dart';
import 'package:phoebix_ui_kit/theme.dart';
import '../widgets.dart';
import '../words.dart';

const maxTabs = 8;
const pollEvery = Duration(seconds: 5);
const prescriptionTypes = ['jpg', 'jpeg', 'png', 'bmp', 'gif', 'pdf', 'webp', 'tif', 'tiff'];

/// The tag a line shows for a medicine that needs a prescription.
const scheduleTags = {'H': 'Rx', 'H1': 'Rx · H1', 'X': 'Rx · X'};

String pctText(int bp) => bp % 100 == 0 ? '${bp ~/ 100}' : (bp / 100).toString();

/// One line of the bill: a quantity of packs or loose units from one batch.
class CartItem {
  CartItem({required this.productId, required this.batchId, required this.name, required this.batch,
      required this.expiry, required this.price, required this.qty, required this.stock, required this.unit,
      required this.perUnit, required this.label, required this.maxDisc, this.schedule = '', String disc = '0'})
      : disc = TextEditingController(text: disc);

  final String productId;
  String batchId;
  final String name;

  /// The Drugs Rules schedule ('', G, H, H1 or X): H and above are tagged on the line.
  final String schedule;
  String batch;
  String expiry;

  /// Paise per unit sold (a pack, or one tablet).
  final int price;
  int qty;
  int stock;
  final String unit;

  /// Base units (tablets) in one of what is sold.
  final int perUnit;
  final String label;

  /// Basis points.
  final int maxDisc;
  final TextEditingController disc;

  /// The typed discount in basis points, or null when it is not a number.
  int? get typedDisc {
    final text = disc.text.trim();
    if (text.isEmpty) return 0;
    try {
      return decimalNumber(text).times(100).roundHalfUp();
    } on FormatException {
      return null;
    }
  }

  int get limit => maxDisc.clamp(0, 10000);

  bool get discOk {
    final typed = typedDisc;
    return typed != null && typed >= 0 && typed <= limit;
  }

  int get discBp => (typedDisc ?? 0).clamp(0, limit);

  int get amount => (qty * price * (10000 - discBp) / 10000).round();
}

/// One open bill.
class BillTab {
  BillTab(this.number);

  final int number;
  final cart = <CartItem>[];
  String? customerId;
  String? doctorId;
  String? offerId;
  String manualKind = 'percent';
  final manualValue = TextEditingController(text: '0');
  final redeem = TextEditingController(text: '0');
  String payment = 'Cash';
  final date = TextEditingController(text: today());
  (String, Uint8List)? prescription;
  Json totals = const {};
  int quoteAsked = 0;

  void clear() {
    for (final item in cart) {
      item.disc.dispose();
    }
    cart.clear();
    redeem.text = '0';
    manualValue.text = '0';
    offerId = null;
    doctorId = null;
    date.text = today();
    prescription = null;
  }

  void dispose() {
    clear();
    manualValue.dispose();
    redeem.dispose();
    date.dispose();
  }
}

class PosPage extends StatefulWidget {
  const PosPage({super.key});

  @override
  State<PosPage> createState() => _PosPageState();
}

class _PosPageState extends State<PosPage> {
  late AppState _app;
  List<Json> _products = [];
  List<Json> _customers = [];
  List<Json> _doctors = [];
  List<Json> _offers = [];
  int? _version;
  var _loaded = false;

  final _tabs = [BillTab(1)];
  var _active = 0;

  final _search = TextEditingController();
  final _searchFocus = FocusNode();
  final _customerFocus = FocusNode();
  final _doctorFocus = FocusNode();
  final _offerFocus = FocusNode(); // kept: the offer dropdown is rebuilt (new key) on each choice
  var _category = 'All';
  var _highlight = -1;
  var _visible = <Json>[];

  var _summaryVisible = true;
  var _showBill = false;

  String? _pendingOrder;
  String? _redirectUrl;
  String _pendingText = '';
  Timer? _poll;

  BillTab get _tab => _tabs[_active];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _app = AppScope.of(context);
    _app.setShortcuts('pos', _shortcut);
    if (_app.dataVersion != _version) {
      _version = _app.dataVersion;
      _reload();
    }
    final request = _app.request;
    if (request != null && request.page == 'pos' && _loaded) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _handleRequest());
    }
  }

  @override
  void dispose() {
    _offerFocus.dispose();
    _app.setShortcuts('pos', null);
    _poll?.cancel();
    for (final tab in _tabs) {
      tab.dispose();
    }
    _search.dispose();
    _searchFocus.dispose();
    _customerFocus.dispose();
    _doctorFocus.dispose();
    super.dispose();
  }

  // ---- data -------------------------------------------------------------------------------------------

  Future<void> _reload() async {
    final api = _app.api;
    try {
      final results = await Future.wait([api.records('inventory.products'), api.records('customers.list'),
        api.records('doctors.list'), api.records('loyalty.usableOffers')]);
      if (!mounted) return;
      setState(() {
        _products = results[0];
        _customers = results[1];
        _doctors = results[2];
        _offers = results[3];
        for (final tab in _tabs) {
          if (tab.customerId != null && !_customers.any((c) => c.str('id') == tab.customerId)) tab.customerId = null;
          if (tab.doctorId != null && !_doctors.any((d) => d.str('id') == tab.doctorId)) tab.doctorId = null;
          if (tab.offerId != null && !_offers.any((o) => o.str('id') == tab.offerId)) tab.offerId = null;
        }
        _loaded = true;
        _filter();
      });
      _requote();
      if (_app.request?.page == 'pos') _handleRequest();
    } on ApiError catch (error) {
      if (error.needsSignIn) await _app.signOut();
    }
  }

  void _handleRequest() {
    final request = _app.takeRequest('pos');
    if (request == null) return;
    switch (request.action) {
      case 'product':
        _pickProduct('${request.value}');
      case 'repeat':
        _loadRepeat((request.value! as Map).cast<String, Object?>());
    }
  }

  Json? _product(String id) => _products.where((p) => p.str('id') == id).firstOrNull;

  Json? get _customer => _customers.where((c) => c.str('id') == _tab.customerId).firstOrNull;

  void _filter() {
    final words = _search.text.trim().toLowerCase().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    _visible = [
      for (final p in _products)
        if ((_category == 'All' || p.str('category') == _category) &&
            words.every('${p.str('name')} ${p.str('brand')} ${p.str('hsn')} ${p.str('barcode')} ${p.str('composition')} '
                    '${p.str('manufacturer')}'
                .toLowerCase()
                .contains))
          p,
    ];
    _highlight = _visible.isEmpty ? -1 : _highlight.clamp(-1, _visible.length - 1);
  }

  Json _request() {
    final tab = _tab;
    return {
      'lines': [
        for (final l in tab.cart)
          {'productId': l.productId, 'batchId': l.batchId, 'qty': l.qty, 'unit': l.unit, 'disc': pctText(l.discBp)},
      ],
      'customerId': tab.customerId,
      'offerId': tab.offerId,
      'doctorId': tab.doctorId,
      'date': tab.date.text.trim(),
      'prescription': tab.prescription == null ? null : {'name': tab.prescription!.$1, 'data': tab.prescription!.$2},
      'manual': tab.offerId != null ? null : [tab.manualKind, tab.manualValue.text.trim().isEmpty ? '0' : tab.manualValue.text.trim()],
      'redeem': (int.tryParse(tab.redeem.text.trim()) ?? 0).clamp(0, 1 << 31),
    };
  }

  /// Ask the services for the totals of the visible bill (latest answer wins).
  void _requote() => unawaited(_quote());

  Future<void> _quote() async {
    final tab = _tab;
    final ask = ++tab.quoteAsked;
    final request = _request()..remove('prescription');
    try {
      final totals = await _app.api.record('billing.quote', {'request': request});
      if (mounted && ask == tab.quoteAsked) setState(() => tab.totals = totals);
    } on ApiError {
      // Figures stay as they were; checkout reports any real problem.
    }
  }

  void _changed() {
    setState(() {});
    _requote();
  }

  // ---- bill tabs ---------------------------------------------------------------------------------------

  bool _newTab() {
    if (_tabs.length >= maxTabs) {
      toast(context, context.l.atMostBillsCanBeOpen(maxTabs));
      return false;
    }
    if (_pendingOrder != null) {
      toast(context, context.l.finishPaymentBeforeNewBill);
      return false;
    }
    setState(() {
      _tabs.add(BillTab(_tabs.map((t) => t.number).reduce((a, b) => a > b ? a : b) + 1));
      _active = _tabs.length - 1;
    });
    _requote();
    _focusSearch();
    return true;
  }

  void _switchTab(int index) {
    if (index == _active || index < 0 || index >= _tabs.length) return;
    if (_pendingOrder != null) {
      toast(context, context.l.finishPaymentBeforeSwitching);
      return;
    }
    setState(() => _active = index);
    _requote();
    _focusSearch();
  }

  Future<void> _closeTab([int? at]) async {
    final index = at ?? _active;
    if (_pendingOrder != null && index == _active) {
      toast(context, context.l.finishPaymentFirst);
      return;
    }
    final tab = _tabs[index];
    if (tab.cart.isNotEmpty &&
        !await confirm(context, context.l.closeBill, context.l.billHasItemsDiscardIt(tab.number),
            action: context.l.discard)) {
      return;
    }
    if (!mounted) return;
    setState(() {
      _tabs.removeAt(index);
      tab.dispose();
      if (_tabs.isEmpty) _tabs.add(BillTab(1));
      if (index < _active || _active >= _tabs.length) _active = (_active - 1).clamp(0, _tabs.length - 1);
    });
    _requote();
  }

  // ---- keyboard ----------------------------------------------------------------------------------------

  bool _shortcut(String action) {
    switch (action) {
      case 'save':
        _checkout('save');
      case 'print':
        _checkout('print');
      case 'newTab':
        _newTab();
      case 'closeTab':
        unawaited(_closeTab());
      case 'nextTab':
        _switchTab((_active + 1) % _tabs.length);
      case 'subs':
        _showSubstitutes();
      case 'info':
        _showInfo();
      case 'rx':
        _attachPrescription();
      case 'summary':
        setState(() => _summaryVisible = !_summaryVisible);
      case 'customer':
        _customerFocus.requestFocus();
      case 'doctor':
        _doctorFocus.requestFocus();
      case 'searchBox':
        _focusSearch();
      default:
        return false;
    }
    return true;
  }

  void _focusSearch() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _searchFocus.requestFocus();
      _search.selection = TextSelection(baseOffset: 0, extentOffset: _search.text.length);
    });
  }

  void _moveHighlight(int step) {
    if (_visible.isEmpty) return;
    setState(() => _highlight = (_highlight + step).clamp(0, _visible.length - 1));
  }

  // ---- adding products ----------------------------------------------------------------------------------

  /// Base units already taken from each batch by the bill.
  Map<String, int> _reserved({CartItem? exclude}) {
    final reserved = <String, int>{};
    for (final line in _tab.cart) {
      if (identical(line, exclude)) continue;
      reserved[line.batchId] = (reserved[line.batchId] ?? 0) + line.qty * line.perUnit;
    }
    return reserved;
  }

  /// Enter in the search box: a scanned barcode adds that product; otherwise the highlighted or only match.
  Future<void> _searchEnter() async {
    final text = _search.text.trim();
    if (text.isEmpty) return;
    if (_highlight >= 0 && _highlight < _visible.length) {
      final id = _visible[_highlight].str('id');
      _clearSearch();
      await _pickProduct(id);
      return;
    }
    Json scan;
    try {
      scan = await _app.api.record('inventory.lookupScan', {'raw': text});
    } on ApiError {
      scan = const {};
    }
    if (!mounted) return;
    final found = scan['product'];
    if (found is Map) {
      _clearSearch();
      await _pickProduct('${found['id']}', batchNo: scan.str('batch').isEmpty ? null : scan.str('batch'));
      return;
    }
    if (_visible.length == 1) {
      final only = _visible.first.str('id');
      _clearSearch();
      await _pickProduct(only);
      return;
    }
    final code = RegExp(r'^\d+$').hasMatch(text.replaceAll(' ', '')) || text.contains('\x1d') || text.startsWith('(01)');
    toast(context, code
        ? context.l.noProductHasBarcodeAddIt(text)
        : context.l.severalProductsMatchPickOneFrom);
    if (code) _clearSearch();
  }

  void _clearSearch() {
    _search.clear();
    setState(() {
      _highlight = -1;
      _filter();
    });
  }

  /// Ask strips + tablets for loose-sale items; otherwise add one pack.
  Future<void> _pickProduct(String productId, {String? batchNo}) async {
    final product = _product(productId);
    if (product == null) {
      toast(context, context.l.selectAProductFirst);
      return;
    }
    final model = Product.fromJson(product);
    if (model.allowLoose && model.packSize > 1) {
      final choice = await showDialog<_Quantity>(context: context,
          builder: (_) => _QuantityDialog(model, _reserved(), batchNo));
      if (choice != null && mounted) {
        final snapshot = [for (final l in _tab.cart) (l, l.qty, l.batchId)];
        final pick = choice.batchNo ?? batchNo;
        final ok = (choice.strips == 0 || _addProduct(productId, unit: 'pack', count: choice.strips, quiet: true, batchNo: pick)) &&
            (choice.tabs == 0 || _addProduct(productId, unit: 'loose', count: choice.tabs, quiet: true, batchNo: pick));
        if (!ok) {
          _restore(snapshot);
          toast(context, context.l.notEnoughStockInWholeStrips);
        }
      }
    } else if (_addProduct(productId, batchNo: batchNo) && !isWide(context)) {
      // On a phone the bill is on the other tab, so say it was added; on the desktop the line is in view.
      toast(context, context.l.added(model.name));
    }
    _focusSearch();
  }

  void _restore(List<(CartItem, int, String)> snapshot) {
    final keep = {for (final (line, _, _) in snapshot) line};
    for (final line in _tab.cart.where((l) => !keep.contains(l))) {
      line.disc.dispose();
    }
    _tab.cart
      ..clear()
      ..addAll([for (final (line, qty, batch) in snapshot) line..qty = qty..batchId = batch]);
    _changed();
  }

  /// The whole quantity from the scanned or chosen batch, when it is unexpired and has enough free stock.
  List<(Batch, int)>? _planFromBatch(Product product, String unit, int count, String batchNo) {
    final batch = product.batches.where((b) => b.batch == batchNo).firstOrNull;
    if (batch == null || rules.isExpired(batch.expiry)) return null;
    final free = batch.stock - (_reserved()[batch.id] ?? 0);
    return free >= rules.baseQty(product, unit, count) ? [(batch, count)] : null;
  }

  /// Add [count] packs or loose units, spread over batches (earliest expiry first). True when added.
  bool _addProduct(String productId, {String unit = 'pack', int count = 1, bool quiet = false, String? batchNo,
      String disc = '0'}) {
    final json = _product(productId);
    if (json == null) {
      if (!quiet) toast(context, context.l.selectAProductFirst);
      return false;
    }
    final product = Product.fromJson(json);
    if (unit == 'loose' && !product.allowLoose) {
      if (!quiet) toast(context, context.l.isSoldOnlyAsAFull(product.name));
      return false;
    }
    final plan = (batchNo == null ? null : _planFromBatch(product, unit, count, batchNo)) ??
        rules.allocate(product, _reserved(), unit, count);
    if (plan == null) {
      if (!quiet) toast(context, context.l.notEnoughUnexpiredStockOf(product.name));
      return false;
    }
    for (final (batch, qty) in plan) {
      final line = _tab.cart.where((l) => l.batchId == batch.id && l.unit == unit).firstOrNull;
      if (line != null) {
        line.qty += qty;
      } else {
        _tab.cart.add(CartItem(productId: product.id, batchId: batch.id, name: product.name, batch: batch.batch,
            expiry: batch.expiry, price: rules.unitPrice(product, unit), qty: qty, stock: batch.stock, unit: unit,
            perUnit: rules.baseQty(product, unit, 1), label: rules.unitLabel(unit, product.packSize),
            maxDisc: product.maxDiscount, schedule: product.schedule, disc: disc));
      }
    }
    _changed();
    return true;
  }

  void _changeQty(CartItem line, int delta) {
    if (delta > 0) {
      final free = line.stock - (_reserved(exclude: line)[line.batchId] ?? 0);
      if ((line.qty + delta) * line.perUnit > free) {
        // This batch is used up; take the extra from the next batch if there is one.
        if (!_addProduct(line.productId, unit: line.unit, count: delta, quiet: true, disc: line.disc.text)) {
          toast(context, context.l.noMoreStockOf(line.name));
        }
        return;
      }
    }
    line.qty += delta;
    if (line.qty <= 0) _remove(line);
    _changed();
  }

  void _remove(CartItem line) {
    _tab.cart.remove(line);
    line.disc.dispose();
    _changed();
  }

  Future<void> _changeBatch(CartItem line, Offset at) async {
    final json = _product(line.productId);
    if (json == null) return;
    final product = Product.fromJson(json);
    final reserved = _reserved(exclude: line);
    final need = line.qty * line.perUnit;
    final choices = [
      for (final b in [...product.batches]..sort((a, b) => a.expiry.compareTo(b.expiry)))
        if (b.id != line.batchId && !rules.isExpired(b.expiry) && b.stock - (reserved[b.id] ?? 0) >= need)
          (b, b.stock - (reserved[b.id] ?? 0)),
    ];
    if (choices.isEmpty) {
      toast(context, context.l.noOtherBatchOfHasEnough(line.name));
      return;
    }
    final chosen = await showMenu<Batch>(
      context: context,
      position: RelativeRect.fromLTRB(at.dx, at.dy, at.dx, at.dy),
      items: [
        for (final (b, free) in choices)
          PopupMenuItem(value: b,
              child: Text(context.l.batchExpFree(b.batch, b.expiry, rules.formatStock(free, product.packSize)))),
      ],
    );
    if (chosen == null || !mounted) return;
    final twin = _tab.cart.where((l) => !identical(l, line) && l.batchId == chosen.id && l.unit == line.unit).firstOrNull;
    if (twin != null) {
      twin.qty += line.qty;
      _remove(line);
    } else {
      line
        ..batchId = chosen.id
        ..batch = chosen.batch
        ..expiry = chosen.expiry
        ..stock = chosen.stock;
      _changed();
    }
    toast(context, context.l.nowBilledFromBatchExp(line.name, chosen.batch, chosen.expiry));
  }

  Future<void> _clearBill() async {
    if (_tab.cart.isNotEmpty &&
        !await confirm(context, context.l.clearBill, context.l.removeEveryItemFromThisBill, action: context.l.clear)) {
      return;
    }
    setState(() {
      for (final l in _tab.cart) {
        l.disc.dispose();
      }
      _tab.cart.clear();
      _tab.redeem.text = '0';
      _tab.prescription = null;
    });
    _requote();
  }

  /// Fill a fresh bill with the items of an earlier bill (BillingService.repeatRequest).
  void _loadRepeat(Json repeat) {
    if (_tab.cart.isNotEmpty && !_newTab()) return;
    setState(() {
      _tab.customerId = _customers.any((c) => c.str('id') == repeat.str('customerId')) ? repeat.str('customerId') : null;
      _tab.doctorId = _doctors.any((d) => d.str('id') == repeat.str('doctorId')) ? repeat.str('doctorId') : null;
    });
    final missing = <String>{};
    for (final item in repeat.objects('items')) {
      if (!_addProduct(item.str('productId'), unit: item.str('unit', 'pack'), count: item.integer('qty'), quiet: true,
          disc: pctText(item.bp('disc')))) {
        missing.add(_product(item.str('productId'))?.str('name') ?? '?');
      }
    }
    toast(context, missing.isEmpty
        ? context.l.billItemsLoadedCheckAndSave
        : context.l.notEnoughStockToRepeat((missing.toList()..sort()).join(', ')));
  }

  // ---- people, prescription, medicine info --------------------------------------------------------------

  Future<void> _newCustomer() async {
    final added = await addCustomer(context);
    if (added == null || !mounted) return;
    _tab
      ..customerId = added.str('id')
      ..redeem.text = '0';
  }

  Future<void> _newDoctor() async {
    final added = await addDoctor(context);
    if (added != null && mounted) _tab.doctorId = added.str('id');
  }

  Future<void> _attachPrescription() async {
    final file = await FilePicker.pickFile(dialogTitle: context.l.attachPrescription, type: FileType.custom,
        allowedExtensions: prescriptionTypes);
    if (file == null || !mounted) return;
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    setState(() => _tab.prescription = (file.name, bytes));
  }

  /// The highlighted product, else the last item on the bill.
  String? get _focusedProduct {
    if (_highlight >= 0 && _highlight < _visible.length) return _visible[_highlight].str('id');
    return _tab.cart.isEmpty ? null : _tab.cart.last.productId;
  }

  void _showInfo() {
    final id = _focusedProduct;
    if (id == null) {
      toast(context, context.l.selectAMedicineFirst);
      return;
    }
    showMedicineInfo(context, id, onAdd: _pickProduct);
  }

  void _showSubstitutes() {
    final id = _focusedProduct;
    if (id == null) {
      toast(context, context.l.selectAMedicineFirst);
      return;
    }
    showSubstitutes(context, id, onAdd: _pickProduct);
  }

  // ---- checkout -------------------------------------------------------------------------------------------

  /// [mode]: 'preview' shows the invoice, 'save' just saves, 'print' saves and opens the invoice to print.
  Future<void> _checkout([String mode = 'preview']) async {
    if (_pendingOrder != null) return;
    final method = _tab.payment;
    final request = _request();
    if (!await _schedulesConfirmed(request) || !mounted) return;
    if (rules.onlineMethods.contains(method)) {
      final started = await guard(context, () => _app.api.record('payments.start', {'request': request, 'method': method}));
      if (started == null || !mounted) return;
      setState(() {
        _pendingOrder = started.str('merchantOrderId');
        _redirectUrl = started.str('redirectUrl');
        _pendingText = context.l.completeThePaymentInYourBrowser;
      });
      await _openPayment();
      _schedulePoll();
      return;
    }
    final sale = await guard(context, () => _app.api.record('billing.checkout', {'request': request, 'payment': method}));
    if (sale != null && mounted) await _saleDone(sale, mode);
  }

  /// Schedule H with neither a doctor nor a prescription: the counter confirms it saw one. H1 and X problems are
  /// refused at checkout with what is missing, so they are not asked about here. False when the bill should wait.
  Future<bool> _schedulesConfirmed(Json request) async {
    if (!_tab.cart.any((l) => l.schedule == 'H')) return true;
    final check = await guard(context, () => _app.api.record('billing.scheduleCheck',
        {'request': {...request, 'hasPrescription': request['prescription'] != null}..remove('prescription')}));
    if (check == null || !mounted) return false;
    final warnings = [for (final w in check['warnings'] as List? ?? const []) '$w'];
    if (warnings.isEmpty) return true;
    return confirm(context, context.l.prescriptionMedicine, context.l.billItAnyway(warnings.join('\n\n')),
        action: context.l.billIt);
  }

  Future<void> _saleDone(Json sale, [String mode = 'preview']) async {
    _dismissPayment();
    setState(_tab.clear);
    _app.dataChanged();
    unawaited(_app.reloadShift());
    toast(context, context.l.savedBilledBy(sale.str('id'), inr(sale.money('total')), sale.obj('soldBy').str('username')));
    if (mode != 'save') await showInvoice(context, sale.str('id'), print: mode == 'print');
    _focusSearch();
  }

  Future<void> _openPayment() async {
    final url = _redirectUrl;
    if (url == null) return;
    final uri = Uri.tryParse(url);
    if (uri == null || !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (mounted) toast(context, context.l.couldNotOpenThePhonepePage(url));
    }
  }

  void _schedulePoll() {
    _poll?.cancel();
    _poll = Timer(pollEvery, () => _checkPayment(quiet: true));
  }

  void _dismissPayment() {
    _poll?.cancel();
    _poll = null;
    if (mounted) setState(() => _pendingOrder = null);
  }

  Future<void> _checkPayment({bool quiet = false}) async {
    final order = _pendingOrder;
    if (order == null) return;
    Json result;
    try {
      result = await _app.api.record('payments.check', {'orderId': order});
    } on ApiError catch (error) {
      if (!mounted || _pendingOrder != order) return;
      if (quiet) {
        setState(() => _pendingText = context.l.willKeepRetrying(shownError(context, error.message)));
        _schedulePoll();
      } else {
        await showMessage(context, 'Phoebix', shownError(context, error.message));
      }
      return;
    }
    if (!mounted || _pendingOrder != order) return;
    switch (result.str('status')) {
      case 'COMPLETED':
        await _saleDone(result.obj('sale'));
      case 'FAILED' || 'EXPIRED':
        _dismissPayment();
        await showMessage(context, 'Phoebix', context.l.thePhonepePaymentNoSaleWas(result.str('status').toLowerCase()));
      case 'RECONCILIATION_REQUIRED':
        _dismissPayment();
        await showMessage(context, 'Phoebix', result.str('message', context.l.reconcileThisPayment));
      default:
        setState(() => _pendingText = context.l.waitingForThePaymentToBe);
        _schedulePoll();
    }
  }

  // ---- layout ---------------------------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    final products = _productsPanel(wide);
    final bill = _billPanel(wide);
    return PageFrame(
      title: context.l.newSaleTitle,
      subtitle: wide ? context.l.scanOrPickProductsApplyRewards : null,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        // A phone on its side: the bills and the Products / Bill switch share one row, so the list keeps the height.
        if (!wide && _short)
          Row(children: [Expanded(child: _tabBar()), const SizedBox(width: 8), _viewSwitch()])
        else
          _tabBar(),
        gap(context, 8),
        if (wide)
          Expanded(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(flex: 4, child: products),
            const SizedBox(width: 12),
            Expanded(flex: 5, child: bill),
          ]))
        else ...[
          if (!_short) ...[_viewSwitch(), gap(context, 8)],
          Expanded(child: _showBill ? bill : products),
        ],
      ]),
    );
  }

  /// A screen too short for the full phone layout: a phone held sideways.
  bool get _short => MediaQuery.sizeOf(context).height < wideMinHeight;

  Widget _viewSwitch() => SegmentedButton<bool>(
        segments: [
          ButtonSegment(value: false, label: Text(context.l.products), icon: Icon(Icons.search)),
          ButtonSegment(value: true, label: Text(context.l.billSegment(inr(_tab.totals.money('total')))),
              icon: Badge(isLabelVisible: _tab.cart.isNotEmpty, label: Text('${_tab.cart.length}'),
                  child: const Icon(Icons.receipt_long_outlined))),
        ],
        selected: {_showBill},
        onSelectionChanged: (s) => setState(() => _showBill = s.first),
      );

  Widget _tabBar() => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          for (var i = 0; i < _tabs.length; i++)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: InputChip(
                label: Text(context.l.billTab(_tabs[i].number, _tabs[i].cart.isEmpty ? '' : ' · ${_tabs[i].cart.length}')),
                selected: i == _active,
                selectedColor: Palette.greenLight,
                showCheckmark: false,
                onPressed: () => _switchTab(i),
                onDeleted: _tabs.length > 1 ? () => _closeTab(i) : null,
                deleteButtonTooltipMessage: context.l.closeBill,
              ),
            ),
          TextButton.icon(onPressed: _newTab, icon: const Icon(Icons.add, size: 18),
              label: Text('${context.l.newBill}${isWide(context) ? ' (Ctrl+T)' : ''}')),
        ]),
      );

  Widget _productsPanel(bool wide) {
    final categories = ['All', ...{for (final p in _products) p.str('category')}.toList()..sort()];
    return Card(
      child: Padding(
        padding: EdgeInsets.all(isCompact(context) ? 8 : 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(
              child: CallbackShortcuts(
                bindings: {
                  const SingleActivator(LogicalKeyboardKey.arrowDown): () => _moveHighlight(1),
                  const SingleActivator(LogicalKeyboardKey.arrowUp): () => _moveHighlight(-1),
                  const SingleActivator(LogicalKeyboardKey.escape): _clearSearch,
                },
                child: TextField(
                  key: const Key('pos-search'),
                  controller: _search,
                  focusNode: _searchFocus,
                  // On a phone only with a hardware keyboard in use: otherwise the on-screen keyboard would cover
                  // the page each time it opens.
                  autofocus: wide || FocusManager.instance.highlightMode == FocusHighlightMode.traditional,
                  decoration: InputDecoration(prefixIcon: const Icon(Icons.qr_code_scanner), labelText: context.l.searchOrScan,
                      suffixIcon: cameraButton(context, (code) {
                        _search.text = code;
                        _searchEnter();
                      })),
                  onChanged: (_) => setState(() {
                    _highlight = -1;
                    _filter();
                  }),
                  onSubmitted: (_) {
                    _searchEnter();
                    _searchFocus.requestFocus();
                  },
                ),
              ),
            ),
            const SizedBox(width: 8),
            DropdownButton<String>(
              value: categories.contains(_category) ? _category : 'All',
              isDense: isCompact(context),
              underline: const SizedBox(),
              items: [for (final c in categories) DropdownMenuItem(value: c, child: Text(c))],
              onChanged: (c) => setState(() {
                _category = c ?? 'All';
                _filter();
              }),
            ),
            if (!wide && _short) ...[
              IconButton(onPressed: _showInfo, icon: const Icon(Icons.info_outline), tooltip: context.l.medicineInfo),
              IconButton(onPressed: _showSubstitutes, icon: const Icon(Icons.swap_horiz), tooltip: context.l.substitutes),
            ],
          ]),
          if (wide)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 6),
              child: Text(context.l.scanABarcodeOrSearchBy, style: TextStyles.small),
            ),
          gap(context, 4),
          Expanded(
            child: !_loaded
                ? const Center(child: CircularProgressIndicator())
                : _visible.isEmpty
                    ? EmptyNote(_products.isEmpty ? context.l.noProductsYetAddThemIn : context.l.noProductMatches)
                    : ListView.separated(
                        itemCount: _visible.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, i) => _productRow(_visible[i], i, wide),
                      ),
          ),
          // On a phone on its side these are icon buttons beside the search instead.
          if (wide || !_short) ...[
            gap(context, 8),
            Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.end, children: [
              OutlinedButton(onPressed: _showInfo, child: Text(context.l.medicineInfo)),
              OutlinedButton(onPressed: _showSubstitutes, child: Text(context.l.substitutes)),
              if (wide)
                FilledButton(
                  onPressed: _highlight < 0 ? null : () => _pickProduct(_visible[_highlight].str('id')),
                  child: Text(context.l.addToBill),
                ),
            ]),
          ],
        ]),
      ),
    );
  }

  Widget _productRow(Json p, int index, bool wide) {
    final product = Product.fromJson(p);
    final sellable = product.batches.any((b) => b.stock > 0 && !rules.isExpired(b.expiry));
    final colour = sellable ? Palette.ink : Palette.muted;
    final loose = product.allowLoose && product.packSize > 1 ? '${inr(rules.unitPrice(product, 'loose'))} / tab · ' : '';
    return ListTile(
      dense: true,
      selected: index == _highlight,
      selectedTileColor: Palette.greenLight,
      selectedColor: Palette.ink,
      title: Text(product.name, style: TextStyle(color: colour, fontWeight: FontWeight.w600)),
      subtitle: Text('${product.category} · '
          '${product.packSize > 1 ? context.l.pricePerStrip(inr(product.price)) : inr(product.price)} · $loose'
          'GST ${product.gst}%', style: TextStyles.small),
      trailing: Text(rules.formatStock(product.stock, product.packSize), style: TextStyle(color: colour)),
      onTap: () => wide ? setState(() => _highlight = index) : _pickProduct(product.id),
      onLongPress: () => showMedicineInfo(context, product.id, onAdd: _pickProduct),
      // A double tap adds on the desktop; a single tap already adds on a phone.
      mouseCursor: SystemMouseCursors.click,
    ).withDoubleTap(wide ? () => _pickProduct(product.id) : null);
  }

  Widget _billPanel(bool wide) {
    final tab = _tab;
    final admin = _app.isAdmin;
    final customer = _customer;
    final totals = tab.totals;
    final online = rules.onlineMethods.contains(tab.payment);
    final busy = _pendingOrder != null;

    final party = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(child: _picker(
          key: ValueKey('customer-${tab.number}-${tab.customerId}-${_customers.length}'),
          focus: _customerFocus,
          label: context.l.patientCustomer,
          empty: context.l.walkInCustomer,
          value: tab.customerId,
          entries: [for (final c in _customers) (c.str('id'), '${c.str('name')} · ${c.str('phone')}')],
          onSelected: (id) {
            tab.customerId = id;
            tab.redeem.text = '0';
            _changed();
          },
        )),
        IconButton(onPressed: _newCustomer, icon: const Icon(Icons.person_add_alt), tooltip: context.l.newCustomer),
      ]),
      gap(context, 8),
      Row(children: [
        Expanded(child: _picker(
          key: ValueKey('doctor-${tab.number}-${tab.doctorId}-${_doctors.length}'),
          focus: _doctorFocus,
          label: context.l.doctor,
          empty: context.l.noDoctor,
          value: tab.doctorId,
          entries: [
            for (final d in _doctors)
              (d.str('id'), context.l.dr(d.str('name'), d.str('specialty').isEmpty ? '' : ' · ${d.str('specialty')}')),
          ],
          onSelected: (id) => setState(() => tab.doctorId = id),
        )),
        IconButton(onPressed: _newDoctor, icon: const Icon(Icons.medical_services_outlined), tooltip: context.l.newDoctor),
      ]),
      gap(context, 8),
      Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
        SizedBox(
          width: 190,
          child: admin
              ? DateField(controller: tab.date, label: context.l.billDate, onChanged: () => setState(() {}))
              : TextField(controller: tab.date, readOnly: true, canRequestFocus: false,
                  decoration: InputDecoration(labelText: context.l.billDate)),
        ),
        if (tab.prescription != null)
          InputChip(
            avatar: const Icon(Icons.attach_file, size: 16),
            label: Text(context.l.rx(tab.prescription!.$1), overflow: TextOverflow.ellipsis),
            onDeleted: () => setState(() => tab.prescription = null),
          )
        else
          OutlinedButton.icon(onPressed: _attachPrescription, icon: const Icon(Icons.attach_file, size: 18),
              label: Text(context.l.prescription)),
      ]),
    ]);

    final lines = tab.cart.isEmpty
        ? EmptyNote(wide ? context.l.noItemsYetDoubleClickA : context.l.noItemsYetAddProducts)
        : Column(mainAxisSize: MainAxisSize.min, children: [
            for (final line in tab.cart) _cartRow(line, wide),
          ]);

    final summary = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      DropdownButtonFormField<String?>(
        key: ValueKey('offer-${tab.number}-${tab.offerId}-${_offers.length}'),
        focusNode: _offerFocus,
        initialValue: tab.offerId,
        isExpanded: true,
        decoration: InputDecoration(labelText: context.l.offer),
        items: [
          DropdownMenuItem(value: null, child: Text(context.l.noOffer)),
          for (final o in _offers)
            DropdownMenuItem(value: o.str('id'), child: Text(context.l.offerWithDiscount(o.str('name'),
                o.str('type') == 'percent' ? '${pctText(o.bp('discount'))}%' : inr(o.money('discount'))))),
        ],
        onChanged: (id) {
          tab.offerId = id;
          _changed();
        },
      ),
      gap(context, 8),
      Row(children: [
        Expanded(child: TextField(
          controller: tab.manualValue,
          enabled: tab.offerId == null,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: context.l.billDiscount),
          onChanged: (_) => _requote(),
        )),
        const SizedBox(width: 8),
        SegmentedButton<String>(
          segments: const [ButtonSegment(value: 'percent', label: Text('%')), ButtonSegment(value: 'fixed', label: Text('₹'))],
          selected: {tab.manualKind},
          onSelectionChanged: tab.offerId != null ? null : (s) {
            tab.manualKind = s.first;
            _changed();
          },
        ),
        const SizedBox(width: 8),
        Expanded(child: TextField(
          controller: tab.redeem,
          enabled: customer != null,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(labelText: context.l.redeemPoints,
              helperText: customer == null ? context.l.selectACustomer
                  : context.l.maxOf(totals.integer('maxRedeem'), customer.integer('points'))),
          onChanged: (_) => _requote(),
        )),
      ]),
      gap(context, 8),
      DefaultTextStyle.merge(
        style: TextStyles.muted,
        child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          if (totals.money('lineDiscount') != 0) Text(context.l.itemDiscounts(inr(totals.money('lineDiscount')))),
          Text(context.l.subtotalLine(inr(totals.money('subtotal')))),
          Text(context.l.billDiscountLine(inr(totals.money('discount')))),
          Text(context.l.gstLine(inr(totals.money('tax')))),
          Text(context.l.pointsLine(inr(pointsToPaise(totals.integer('redeem'))))),
        ]),
      ),
    ]);

    final heading = Row(children: [
      Expanded(child: Text(tab.cart.isEmpty ? context.l.billIsEmpty
          : context.l.itemsInBill(tab.cart.length), style: TextStyles.muted)),
      TextButton(onPressed: () => setState(() => _summaryVisible = !_summaryVisible),
          child: Text('${_summaryVisible ? context.l.hideSummary : context.l.showSummary}${wide ? ' (Alt+F)' : ''}')),
      TextButton(onPressed: tab.cart.isEmpty ? null : _clearBill, child: Text(context.l.clear)),
    ]);

    final pay = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Align(alignment: Alignment.centerRight,
          child: Text(inr(totals.money('total')), key: const Key('pos-total'), style: TextStyles.stat)),
      gap(context, 6),
      SegmentedButton<String>(
        segments: [for (final m in rules.paymentMethods) ButtonSegment(value: m, label: Text(m))],
        selected: {tab.payment},
        onSelectionChanged: busy ? null : (s) => setState(() => tab.payment = s.first),
      ),
      gap(context, 8),
      Row(children: [
        Expanded(
          child: FilledButton(
            key: const Key('pos-checkout'),
            onPressed: busy ? null : () => _checkout(),
            child: Text(online ? context.l.payWithPhonepe : context.l.checkout),
          ),
        ),
        if (wide) ...[
          const SizedBox(width: 8),
          OutlinedButton(onPressed: busy || online ? null : () => _checkout('save'),
              child: Text('${context.l.save}${wide ? ' (Ctrl+S)' : ''}')),
        ],
      ]),
      if (busy)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_pendingText),
            Wrap(spacing: 8, children: [
              TextButton(onPressed: () => _checkPayment(), child: Text(context.l.checkPaymentStatus)),
              TextButton(onPressed: _openPayment, child: Text(context.l.reopenPhonepe)),
              TextButton(onPressed: _dismissPayment, child: Text(context.l.dismiss)),
            ]),
          ]),
        ),
    ]);

    return Card(
      child: Padding(
        padding: EdgeInsets.all(isCompact(context) ? 8 : 12),
        child: wide
            // The summary scrolls with the lines, under them: on a PC window of the usual height there is no
            // room for both above the total, and the lines must not be squeezed out (or the panel overflow).
            // The total, payment and Checkout stay in view below.
            ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                party,
                const Divider(height: 20),
                Expanded(child: SingleChildScrollView(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [lines, if (_summaryVisible) ...[const Divider(height: 20), summary]]))),
                const Divider(height: 12),
                heading,
                pay,
              ])
            : ListView(children: [
                party, const Divider(height: 20), lines, const Divider(height: 12), heading,
                if (_summaryVisible) summary, pay,
              ]),
      ),
    );
  }

  /// A searchable list with an empty choice first; selecting gives the id, or null for the empty choice.
  Widget _picker({required Key key, required FocusNode focus, required String label, required String empty,
      required String? value, required List<(String, String)> entries, required ValueChanged<String?> onSelected}) =>
      PickerField<String>(
        key: key,
        focusNode: focus,
        label: label,
        initialSelection: value ?? '',
        menuHeight: 320,
        entries: [
          DropdownMenuEntry(value: '', label: empty),
          for (final (id, text) in entries) DropdownMenuEntry(value: id, label: text),
        ],
        onSelected: (id) => onSelected(id == null || id.isEmpty ? null : id),
      );

  Widget _cartRow(CartItem line, bool wide) {
    final label = line.label.isEmpty ? '' : ' ${line.label}${line.qty != 1 ? 's' : ''}';
    final batchText = line.expiry.isEmpty ? '${context.l.batch} ${line.batch}' : context.l.batchExp(line.batch, line.expiry);
    // The name and batch together are one button (reached with Tab, at least 48 dp tall) that changes the batch.
    final name = Builder(
      builder: (context) => Semantics(
        button: true,
        label: '${line.name}, $batchText',
        hint: context.l.changeBatch,
        excludeSemantics: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(6),
          onTap: () {
            final box = context.findRenderObject()! as RenderBox;
            _changeBatch(line, box.localToGlobal(Offset(0, box.size.height)));
          },
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center,
                children: [
              Text.rich(TextSpan(children: [
                TextSpan(text: line.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                if (scheduleTags[line.schedule] case final tag?)
                  TextSpan(text: '  $tag', style: const TextStyle(color: Palette.coral, fontWeight: FontWeight.w700,
                      fontSize: 12)),
              ])),
              Row(mainAxisSize: MainAxisSize.min, children: [
                Flexible(child: Text(batchText, style: TextStyles.small)),
                const Icon(Icons.arrow_drop_down, size: 18, color: Palette.muted),
              ]),
            ]),
          ),
        ),
      ),
    );
    final qty = Row(mainAxisSize: MainAxisSize.min, children: [
      IconButton(visualDensity: VisualDensity.compact, icon: const Icon(Icons.remove, color: Palette.green, size: 18),
          tooltip: context.l.oneLess, onPressed: () => _changeQty(line, -1)),
      Text('${line.qty}$label', style: const TextStyle(fontWeight: FontWeight.w700)),
      IconButton(visualDensity: VisualDensity.compact, icon: const Icon(Icons.add, color: Palette.green, size: 18),
          tooltip: context.l.oneMore, onPressed: () => _changeQty(line, 1)),
    ]);
    final disc = SizedBox(
      width: 72,
      child: TextField(
        controller: line.disc,
        textAlign: TextAlign.center,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        style: TextStyle(color: line.discOk ? Palette.ink : Palette.coral),
        // A short visible label; a screen reader hears which line it belongs to. Too high a discount is said in
        // words, not only by colour.
        decoration: InputDecoration(
            label: Text(context.l.disc, semanticsLabel: context.l.discountOn(line.name)),
            suffixText: '%',
            isDense: true,
            errorText: line.discOk ? null : context.l.overLimit,
            errorMaxLines: 2,
            contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 14)),
        onChanged: (_) => _changed(),
      ),
    );
    final amount = Text(inr(line.amount), style: const TextStyle(fontWeight: FontWeight.w700));
    final remove = IconButton(icon: const Icon(Icons.close, color: Palette.coral, size: 18), tooltip: context.l.removeItem(line.name),
        onPressed: () => _remove(line));
    return Container(
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Palette.line))),
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: wide
          ? Row(children: [
              Expanded(child: name),
              qty,
              SizedBox(width: 80, child: Text(inr(line.price), textAlign: TextAlign.right)),
              const SizedBox(width: 8),
              disc,
              SizedBox(width: 90, child: Align(alignment: Alignment.centerRight, child: amount)),
              remove,
            ])
          : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [Expanded(child: name), remove]),
              Row(children: [
                qty,
                Expanded(child: Text('× ${inr(line.price)}', style: TextStyles.muted, overflow: TextOverflow.ellipsis)),
                disc,
                const SizedBox(width: 8),
                amount,
              ]),
            ]),
    );
  }
}

extension on Widget {
  /// Adds a double-tap action without taking over single taps.
  Widget withDoubleTap(VoidCallback? onDoubleTap) =>
      onDoubleTap == null ? this : GestureDetector(onDoubleTap: onDoubleTap, child: this);
}

// ---- strips and loose tablets ------------------------------------------------------------------------------

class _Quantity {
  const _Quantity(this.strips, this.tabs, this.batchNo);

  final int strips;
  final int tabs;
  final String? batchNo;
}

/// How many strips and/or loose tablets, and optionally which batch.
class _QuantityDialog extends StatefulWidget {
  const _QuantityDialog(this.product, this.reserved, this.batchNo);

  final Product product;
  final Map<String, int> reserved;
  final String? batchNo;

  @override
  State<_QuantityDialog> createState() => _QuantityDialogState();
}

class _QuantityDialogState extends State<_QuantityDialog> {
  late final Product p = widget.product;
  late final (int, int) free = rules.freeUnits(p, widget.reserved);
  late final _strips = TextEditingController(text: free.$2 > 0 ? '1' : '0');
  late final _tabs = TextEditingController(text: free.$2 > 0 ? '0' : '1');
  late final List<Batch> _batches = [
    for (final b in [...p.batches]..sort((a, b) => a.expiry.compareTo(b.expiry)))
      if (b.stock - (widget.reserved[b.id] ?? 0) > 0 && !rules.isExpired(b.expiry)) b,
  ];
  late String? _batch = _batches.any((b) => b.batch == widget.batchNo) ? widget.batchNo : null;
  String? _error;

  @override
  void dispose() {
    _strips.dispose();
    _tabs.dispose();
    super.dispose();
  }

  (int, int)? get _counts {
    final strips = int.tryParse(_strips.text.trim().isEmpty ? '0' : _strips.text.trim());
    final tabs = int.tryParse(_tabs.text.trim().isEmpty ? '0' : _tabs.text.trim());
    if (strips == null || tabs == null || strips < 0 || tabs < 0) return null;
    return (strips, tabs);
  }

  void _submit([(int, int)? preset]) {
    final counts = preset ?? _counts;
    if (counts == null) {
      setState(() => _error = context.l.enterWholeNumbers0OrMore);
      return;
    }
    final (strips, tabs) = counts;
    if (strips == 0 && tabs == 0) {
      setState(() => _error = context.l.enterAtLeastOneStripOr);
      return;
    }
    final (units, packs) = free;
    if (strips * p.packSize + tabs > units || strips > packs) {
      setState(() => _error = context.l.onlyAvailable(rules.formatStock(units, p.packSize)));
      return;
    }
    Navigator.pop(context, _Quantity(strips, tabs, _batch));
  }

  @override
  Widget build(BuildContext context) {
    final (units, packs) = free;
    final strip = rules.unitPrice(p, 'pack');
    final tab = rules.unitPrice(p, 'loose');
    final counts = _counts;
    final presets = [
      (context.l.n1Strip, 1, 0), (context.l.n2Strips, 2, 0), (context.l.n1Tablet, 0, 1),
      if (p.packSize ~/ 2 > 1) (context.l.tablets(p.packSize ~/ 2), 0, p.packSize ~/ 2),
    ].where((x) => x.$2 <= packs && x.$3 <= units);
    Widget count(String label, TextEditingController controller, String hint, {bool focus = false}) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(children: [
            // The label is the field's own, so a screen reader says which count it is.
            SizedBox(width: 150, child: TextField(controller: controller, autofocus: focus, keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: label),
                onChanged: (_) => setState(() {}), onSubmitted: (_) => _submit())),
            const SizedBox(width: 10),
            Expanded(child: Text(hint, style: TextStyles.muted)),
          ]),
        );
    return AlertDialog(
      title: Text(context.l.addName(p.name)),
      // Scrolls on a phone held sideways, where the quick choices and total do not fit.
      scrollable: true,
      content: SizedBox(
        width: 440,
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(context.l.tabletsPerStripAvailable(p.packSize, rules.formatStock(units, p.packSize)), style: TextStyles.muted),
          gap(context, 12),
          count(context.l.strips, _strips, context.l.timesPerStrip(inr(strip)), focus: packs > 0),
          count(context.l.looseTablets, _tabs, context.l.perTablet(inr(tab)), focus: packs == 0),
          DropdownButtonFormField<String?>(
            initialValue: _batch,
            isExpanded: true,
            decoration: InputDecoration(labelText: context.l.batch),
            items: [
              DropdownMenuItem(value: null, child: Text(context.l.earliestExpiryAutomatic)),
              for (final b in _batches)
                DropdownMenuItem(value: b.batch, child: Text(context.l.batchExpStock(b.batch, b.expiry,
                    rules.formatStock(b.stock - (widget.reserved[b.id] ?? 0), p.packSize)))),
            ],
            onChanged: (b) => setState(() => _batch = b),
          ),
          gap(context, 10),
          Wrap(spacing: 6, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
            Text(context.l.quick, style: TextStyles.muted),
            for (final (text, s, t) in presets) ActionChip(label: Text(text), onPressed: () => _submit((s, t))),
          ]),
          gap(context, 12),
          Align(
            alignment: Alignment.centerRight,
            // Prices here are before GST, which the bill adds.
            child: Text(counts == null ? context.l.enterWholeNumbers : '${inr(counts.$1 * strip + counts.$2 * tab)} + GST',
                style: TextStyles.h2),
          ),
          if (_error != null) Padding(padding: const EdgeInsets.only(top: 8), child: ErrorNote(_error!)),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(context.l.cancel)),
        FilledButton(onPressed: _submit, child: Text(context.l.addToBill)),
      ],
    );
  }
}
