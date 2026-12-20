import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Une ligne du panier : un produit d'une pharmacie (un lot en vente).
class CartLine {
  CartLine({
    required this.stockId,
    required this.name,
    required this.price,
    required this.pharmacyId,
    required this.pharmacy,
    this.molecule = '',
    this.image = '',
    this.rx = false,
    this.quantity = 1,
    this.max = Cart.maxPerItem,
  });

  factory CartLine.fromJson(Map<String, dynamic> j) => CartLine(
    stockId: j['stock_id'] as int,
    name: (j['name'] ?? '') as String,
    molecule: (j['molecule'] ?? '') as String,
    image: (j['image'] ?? '') as String,
    price: (j['price'] as num?) ?? 0,
    pharmacyId: (j['pharmacy_id'] ?? 0) as int,
    pharmacy: (j['pharmacy'] ?? '') as String,
    rx: (j['rx'] ?? false) as bool,
    quantity: (j['quantity'] ?? 1) as int,
    max: (j['max'] ?? j['available'] ?? Cart.maxPerItem) as int,
  );

  final int stockId;
  final String name;
  final String molecule;

  /// Photo du produit (adresse renvoyée par le serveur), vide s'il n'y en a pas.
  final String image;
  final num price;
  final int pharmacyId;
  final String pharmacy;
  final bool rx;
  int quantity;
  int max;

  Map<String, dynamic> toJson() => {
    'stock_id': stockId,
    'name': name,
    'molecule': molecule,
    'image': image,
    'price': price,
    'pharmacy_id': pharmacyId,
    'pharmacy': pharmacy,
    'rx': rx,
    'quantity': quantity,
    'max': max,
  };
}

/// Panier du patient, comme sur le site : rangé par pharmacie,
/// une réservation par pharmacie, au plus 20 boîtes par produit.
/// Il reste sur le téléphone entre deux ouvertures de l'application.
class Cart extends ChangeNotifier {
  Cart({FlutterSecureStorage? storage, this.persist = true})
    : _storage = storage ?? const FlutterSecureStorage();

  static const maxPerItem = 20;
  static const _key = 'aphya.cart';

  final FlutterSecureStorage _storage;
  final bool persist;
  final List<CartLine> _lines = [];

  /// Compte à qui appartient le panier : il n'est jamais montré à un autre.
  int? _owner;
  bool _loaded = false;
  bool _ownerKnown = false;
  int? _pendingOwner;

  List<CartLine> get lines => List.unmodifiable(_lines);
  bool get isEmpty => _lines.isEmpty;

  /// Nombre de produits différents (le badge du site compte les lignes).
  int get count => _lines.length;

  int quantityOf(int stockId) => _lines
      .where((l) => l.stockId == stockId)
      .fold(0, (a, l) => a + l.quantity);

  /// Lignes rangées par pharmacie, dans l'ordre d'ajout.
  Map<int, List<CartLine>> get byPharmacy {
    final out = <int, List<CartLine>>{};
    for (final l in _lines) {
      out.putIfAbsent(l.pharmacyId, () => []).add(l);
    }
    return out;
  }

  Future<void> load() async {
    if (persist) {
      try {
        final raw = await _storage.read(key: _key);
        if (raw != null) {
          final data = jsonDecode(raw);
          // Ancien format (liste sans propriétaire) : on ne sait pas à qui il est.
          final list = data is Map
              ? data['lines'] as List? ?? const []
              : const [];
          _owner = data is Map ? data['owner'] as int? : null;
          _lines
            ..clear()
            ..addAll(list.cast<Map<String, dynamic>>().map(CartLine.fromJson));
        }
      } catch (_) {
        // Panier illisible : on repart d'un panier vide.
        _lines.clear();
      }
    }
    _loaded = true;
    if (_ownerKnown) _applyOwner(_pendingOwner);
    notifyListeners();
  }

  /// À appeler quand l'utilisateur connecté change (connexion, déconnexion,
  /// session expirée). Le panier d'un autre compte est effacé.
  void bindOwner(int? userId) {
    _ownerKnown = true;
    _pendingOwner = userId;
    if (_loaded) _applyOwner(userId);
  }

  void _applyOwner(int? userId) {
    if (userId == null) {
      if (_lines.isNotEmpty || _owner != null) {
        _owner = null;
        _lines.clear();
        _save();
      }
      return;
    }
    if (_owner != userId) {
      _owner = userId;
      _lines.clear();
      _save();
    }
  }

  void _save() {
    notifyListeners();
    if (persist) {
      _storage
          .write(
            key: _key,
            value: jsonEncode({
              'owner': _owner,
              'lines': _lines.map((l) => l.toJson()).toList(),
            }),
          )
          .catchError((_) {});
    }
  }

  /// Ajoute un produit ; renvoie la quantité finale dans le panier.
  int add(CartLine line) {
    final existing = _lines.where((l) => l.stockId == line.stockId).firstOrNull;
    final limit = line.max.clamp(1, maxPerItem);
    if (existing != null) {
      existing.max = limit;
      existing.quantity = (existing.quantity + line.quantity).clamp(1, limit);
      _save();
      return existing.quantity;
    }
    line
      ..max = limit
      ..quantity = line.quantity.clamp(1, limit);
    _lines.add(line);
    _save();
    return line.quantity;
  }

  void setQuantity(int stockId, int quantity) {
    final line = _lines.where((l) => l.stockId == stockId).firstOrNull;
    if (line == null) return;
    if (quantity <= 0) {
      _lines.remove(line);
    } else {
      line.quantity = quantity.clamp(1, line.max.clamp(1, maxPerItem));
    }
    _save();
  }

  void remove(int stockId) {
    _lines.removeWhere((l) => l.stockId == stockId);
    _save();
  }

  void removePharmacy(int pharmacyId) {
    _lines.removeWhere((l) => l.pharmacyId == pharmacyId);
    _save();
  }

  void clear() {
    _lines.clear();
    _save();
  }

  /// Met à jour le panier avec la réponse du serveur (patient/cart/).
  void syncFrom(Map<String, dynamic> data) {
    final missing = (data['missing'] as List? ?? const []).cast<int>().toSet();
    _lines.removeWhere((l) => missing.contains(l.stockId));
    for (final g in (data['groups'] as List? ?? const [])) {
      for (final raw in ((g as Map)['lines'] as List)) {
        final j = (raw as Map).cast<String, dynamic>();
        final line = _lines
            .where((l) => l.stockId == j['stock_id'])
            .firstOrNull;
        if (line == null) continue;
        line
          ..max = (j['max'] as int?) ?? line.max
          ..quantity = (j['quantity'] as int?) ?? line.quantity;
      }
    }
    _save();
  }

  Map<String, dynamic> payload([int? pharmacyId]) => {
    'lines': [
      for (final l in _lines)
        if (pharmacyId == null || l.pharmacyId == pharmacyId)
          {'stock_id': l.stockId, 'quantity': l.quantity},
    ],
  };
}

/// Accès au panier depuis les écrans patient.
class CartScope extends InheritedNotifier<Cart> {
  const CartScope({super.key, required Cart cart, required super.child})
    : super(notifier: cart);

  static Cart of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<CartScope>()!.notifier!;

  static Cart read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<CartScope>()!.notifier!;
}
