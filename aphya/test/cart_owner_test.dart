import 'package:aphya/api/cart.dart';
import 'package:flutter_test/flutter_test.dart';

CartLine line() => CartLine.fromJson({
  'stock_id': 1,
  'pharmacy_id': 2,
  'pharmacy': 'P',
  'name': 'Doliprane',
  'price': 1500,
  'quantity': 2,
  'max': 10,
});

void main() {
  test(
    'le panier est effacé à la déconnexion et au changement de compte',
    () async {
      final cart = Cart(persist: false);
      cart.bindOwner(7);
      await cart.load();
      cart.add(line());
      expect(cart.count, 1);
      cart.bindOwner(7);
      expect(cart.count, 1);
      cart.bindOwner(null);
      expect(cart.isEmpty, isTrue);
      cart.bindOwner(8);
      cart.add(line());
      cart.bindOwner(9);
      expect(cart.isEmpty, isTrue);
    },
  );
}
