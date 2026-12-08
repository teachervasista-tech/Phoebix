part of 'store.dart';

/// The most central products one list answer gives; the app asks the owner to search for the rest.
const maxCentralRows = 300;

/// The central product list: one list of products and prices for every branch of a pharmacy, kept by its owners.
///
/// Every change goes to every branch as a [CommandKind.product] command. The branch links it to its own product
/// (or adds it with no stock), takes its details, and takes its price unless it keeps its own price there. The
/// branch's product then carries the central id and whether it keeps its own price ('central_id', 'local_price'),
/// which reach the head office with its pushes: that is how the head office knows each branch's price. A branch
/// that follows the head office but shows another price (its staff changed it) is sent the central price again.
extension CentralProducts on HqStore {
  /// The central products, by name; only those matching [search] when given. Each has its details and how many of
  /// the branches [owner] sees have it linked, keep their own price, or show another price.
  Map<String, Object?> centralProducts(Owner owner, {String search = ''}) {
    final visible = {for (final b in branchesFor(owner)) b['id']};
    final at = _linkedAt(owner.orgId);
    final query = search.trim().toLowerCase();
    final listed = [
      for (final (id, data) in _central(owner.orgId))
        if (query.isEmpty ||
            ['name', 'brand', 'barcode', 'composition'].any((k) => '${data[k] ?? ''}'.toLowerCase().contains(query)))
          _summary(id, data, [for (final e in (at[id] ?? const {}).entries) if (visible.contains(e.key)) e.value]),
    ]..sort((a, b) => '${a['name']}'.toLowerCase().compareTo('${b['name']}'.toLowerCase()));
    return {'products': listed.take(maxCentralRows).toList(), 'more': listed.length > maxCentralRows,
        'total': _db.select('SELECT COUNT(*) AS n FROM central_products WHERE org_id = ?', [owner.orgId]).first['n']};
  }

  /// One central product, with its price at each branch [owner] sees, or throws [Refusal].
  Map<String, Object?> centralProduct(Owner owner, String id) {
    final data = _centralData(owner.orgId, id);
    if (data == null) throw const Refusal(404, 'No such product in the central list.');
    final at = _linkedAt(owner.orgId)[id] ?? const {};
    final waiting = {
      for (final r in _db.select('SELECT DISTINCT branch_id FROM commands WHERE kind = ? AND acked_at IS NULL '
          "AND json_extract(data, '\$.centralId') = ?", [CommandKind.product, id]))
        r['branch_id'],
    };
    final branches = [
      for (final b in branchesFor(owner))
        {'id': b['id'], 'name': b['name'], 'waiting': waiting.contains(b['id']), ...?at[b['id']]},
    ];
    return {'product': _summary(id, data, [for (final b in branches) if (b['productId'] != null) b]),
        'branches': branches};
  }

  /// A new central product ([id] null) or a change to one, from the product form (prices in rupees, as the
  /// branch app's form sends them). Owners only. Every branch is sent it. Gives [centralProduct].
  Map<String, Object?> saveCentralProduct(Owner owner, String? id, Object? form) {
    _mustOwn(owner);
    if (form is! Map) throw const Refusal(400, 'The request is not a product.');
    final rules.NewProduct clean;
    try {
      clean = rules.validateProduct({...form.cast<String, Object?>(), 'stock': 0});
    } on RuleError catch (error) {
      throw Refusal(400, error.message);
    }
    final p = clean.product;
    final data = {
      'name': p.name, 'brand': p.brand, 'category': p.category, 'hsn': p.hsn, 'gst': p.gst, 'price': p.price,
      'mrp': p.mrp, 'unitsPerPack': p.unitsPerPack, 'allowLoose': p.allowLoose, 'barcode': p.barcode,
      'manufacturer': p.manufacturer, 'composition': p.composition,
    };
    final saved = _transaction(() {
      if (id != null && _centralData(owner.orgId, id) == null) {
        throw const Refusal(404, 'No such product in the central list.');
      }
      if (p.barcode.isNotEmpty) {
        for (final (other, d) in _central(owner.orgId)) {
          if (other != id && d['barcode'] == p.barcode) {
            throw Refusal(400, 'Barcode ${p.barcode} already belongs to ${d['name']}.');
          }
        }
      }
      final key = id ?? _newCentral(owner, data);
      if (id != null) {
        _db.execute('UPDATE central_products SET data = ?, updated_by = ?, updated_at = ? WHERE org_id = ? AND id = ?',
            [jsonEncode(data), owner.username, _now, owner.orgId, id]);
      }
      for (final branch in _liveBranches(owner.orgId)) {
        _sendCentral(branch, key, data, _matcher(branch));
      }
      return key;
    });
    return centralProduct(owner, saved);
  }

  /// Fills the central list from [branchId]'s products as it last sent them: each one not yet in the list (by
  /// barcode, else by name) is added, and every branch is sent it. Owners only. Gives {added, skipped}.
  Map<String, Object?> importCentralProducts(Owner owner, Object? branchId) {
    _mustOwn(owner);
    final source = branchesFor(owner).where((b) => b['id'] == branchId).firstOrNull;
    if (source == null) throw const Refusal(400, 'Choose the branch to take the products from.');
    final products = Book(records(source['id']! as String)).products;
    if (products.isEmpty) throw Refusal(400, '${source['name']} has not sent any products yet.');
    return _transaction(() {
      final barcodes = <String>{};
      final names = <String>{};
      for (final (_, d) in _central(owner.orgId)) {
        if ('${d['barcode'] ?? ''}'.isNotEmpty) barcodes.add('${d['barcode']}');
        names.add('${d['name']}'.trim().toLowerCase());
      }
      final added = <(String, Map<String, Object?>)>[];
      var skipped = 0;
      for (final p in products) {
        final barcode = '${p['barcode'] ?? ''}'.trim();
        final name = '${p['name']}'.trim().toLowerCase();
        if (barcode.isNotEmpty ? barcodes.contains(barcode) : names.contains(name)) {
          skipped++;
          continue;
        }
        final data = {for (final k in CentralProduct.details) k: p[k]};
        added.add((_newCentral(owner, data), data));
        if (barcode.isNotEmpty) barcodes.add(barcode);
        names.add(name);
      }
      for (final branch in _liveBranches(owner.orgId)) {
        final match = _matcher(branch);
        for (final (id, data) in added) {
          _sendCentral(branch, id, data, match);
        }
      }
      return {'added': added.length, 'skipped': skipped};
    });
  }

  /// A newly enrolled [branchId] is sent the whole central list. Runs inside the enrolment's transaction.
  void _centralToNewBranch(String orgId, String branchId) {
    for (final (id, data) in _central(orgId)) {
      _sendCentral(branchId, id, data, (_, _) => null);
    }
  }

  /// A product row [branch] pushed ([data]: its products table's columns): when it follows the head office's
  /// price but shows another one, and nothing is on its way to it yet, it is sent the central price again. Runs
  /// inside the push's transaction.
  void _productFromBranch(Branch branch, String productId, Map<String, Object?> data) {
    final centralId = '${data['central_id'] ?? ''}';
    if (centralId.isEmpty || data['local_price'] == 1) return;
    final central = _centralData(branch.orgId, centralId);
    if (central == null || (central['price'] == data['price'] && central['mrp'] == data['mrp'])) return;
    if (_db.select('SELECT 1 FROM commands WHERE branch_id = ? AND kind = ? AND acked_at IS NULL '
        "AND json_extract(data, '\$.centralId') = ? LIMIT 1", [branch.id, CommandKind.product, centralId]).isNotEmpty) {
      return;
    }
    _sendCentral(branch.id, centralId, central, (_, _) => productId);
  }

  void _mustOwn(Owner owner) {
    if (owner.role != 'owner') throw const Refusal(403, 'Only an owner can change the central product list.');
  }

  String _newCentral(Owner owner, Map<String, Object?> data) {
    final seq = (_db.select('SELECT COALESCE(MAX(seq), 0) AS top FROM central_products WHERE org_id = ?',
            [owner.orgId]).first['top'] as int) + 1;
    final id = 'CP-${'$seq'.padLeft(4, '0')}';
    _db.execute('INSERT INTO central_products (org_id, id, seq, data, created_by, created_at, updated_by, updated_at) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?)', [owner.orgId, id, seq, jsonEncode(data), owner.username, _now,
            owner.username, _now]);
    return id;
  }

  void _sendCentral(String branchId, String id, Map<String, Object?> data,
      String? Function(String id, Map<String, Object?> data) match) {
    final productId = match(id, data);
    _db.execute('INSERT INTO commands (branch_id, kind, data, created_at) VALUES (?, ?, ?, ?)', [branchId,
        CommandKind.product, jsonEncode({CentralProduct.id: id, CentralProduct.productId: ?productId, ...data}), _now]);
  }

  /// Which of [branchId]'s products, as it last sent them, a central product is: the one linked to it, else the
  /// unlinked one with its barcode, else the unlinked one with its name.
  String? Function(String id, Map<String, Object?> data) _matcher(String branchId) {
    final linked = <String, String>{};
    final byBarcode = <String, String>{};
    final byName = <String, String>{};
    for (final r in _db.select('SELECT entity_id, data FROM branch_rows WHERE branch_id = ? AND entity = ? AND deleted = 0 '
        'ORDER BY entity_id', [branchId, Entity.product])) {
      final p = (jsonDecode(r['data'] as String) as Map).cast<String, Object?>();
      final productId = r['entity_id'] as String;
      final centralId = '${p['central_id'] ?? ''}';
      if (centralId.isNotEmpty) {
        linked[centralId] = productId;
        continue;
      }
      final barcode = '${p['barcode'] ?? ''}'.trim();
      if (barcode.isNotEmpty) byBarcode.putIfAbsent(barcode, () => productId);
      byName.putIfAbsent('${p['name']}'.trim().toLowerCase(), () => productId);
    }
    return (id, data) {
      final barcode = '${data['barcode'] ?? ''}'.trim();
      return linked[id] ??
          (barcode.isEmpty ? null : byBarcode[barcode]) ??
          byName['${data['name']}'.trim().toLowerCase()];
    };
  }

  List<String> _liveBranches(String orgId) => [
        for (final r in _db.select('SELECT id FROM branches WHERE org_id = ? AND revoked_at IS NULL ORDER BY name', [orgId]))
          r['id'] as String,
      ];

  List<(String, Map<String, Object?>)> _central(String orgId) => [
        for (final r in _db.select('SELECT id, data FROM central_products WHERE org_id = ? ORDER BY seq', [orgId]))
          (r['id'] as String, (jsonDecode(r['data'] as String) as Map).cast<String, Object?>()),
      ];

  Map<String, Object?>? _centralData(String orgId, String id) {
    final rows = _db.select('SELECT data FROM central_products WHERE org_id = ? AND id = ?', [orgId, id]);
    return rows.isEmpty ? null : (jsonDecode(rows.first['data'] as String) as Map).cast<String, Object?>();
  }

  /// For each central id, each live branch's product linked to it: {branchId: {productId, price, mrp, localPrice}}.
  Map<String, Map<String, Map<String, Object?>>> _linkedAt(String orgId) {
    final out = <String, Map<String, Map<String, Object?>>>{};
    for (final r in _db.select("SELECT r.branch_id, r.entity_id, json_extract(r.data, '\$.central_id') AS central_id, "
        "json_extract(r.data, '\$.price') AS price, json_extract(r.data, '\$.mrp') AS mrp, "
        "json_extract(r.data, '\$.local_price') AS local_price FROM branch_rows r JOIN branches b ON b.id = r.branch_id "
        'WHERE b.org_id = ? AND b.revoked_at IS NULL AND r.entity = ? AND r.deleted = 0 '
        "AND COALESCE(json_extract(r.data, '\$.central_id'), '') <> ''", [orgId, Entity.product])) {
      (out[r['central_id'] as String] ??= {})[r['branch_id'] as String] = {'productId': r['entity_id'],
          'price': r['price'], 'mrp': r['mrp'], 'localPrice': r['local_price'] == 1};
    }
    return out;
  }

  /// A central product's details and id, with counts over the branches that have it linked ([at]): how many keep
  /// their own price, show another price than the list's, and show another price without keeping their own (the
  /// change has not reached them yet).
  static Map<String, Object?> _summary(String id, Map<String, Object?> data, List<Map<String, Object?>> at) {
    bool other(Map<String, Object?> b) => b['price'] != data['price'] || b['mrp'] != data['mrp'];
    return {
      'id': id, ...data, 'linked': at.length,
      'ownPrice': at.where((b) => b['localPrice'] == true).length,
      'otherPrice': at.where(other).length,
      'behind': at.where((b) => b['localPrice'] != true && other(b)).length,
    };
  }
}
