import 'package:flutter_test/flutter_test.dart';
import 'package:teexpress/src/models.dart';

CartLine line({required int variantId, int quantity = 1, double price = 12.99, String title = 'Core Tee'}) {
  return CartLine(
    variantId: variantId,
    productId: 100,
    title: title,
    variantTitle: 'Black / M',
    price: price,
    quantity: quantity,
  );
}

void main() {
  test('builds a Shopify cart permalink from variant ids and quantities', () {
    final url = cartPermalink([
      line(variantId: 55372629639514, quantity: 2),
      line(variantId: 55372629639522, quantity: 1, price: 15),
    ]);
    expect(url, 'https://www.teexpress.co.uk/cart/55372629639514:2,55372629639522:1');
    expect(url, isNot(contains('TEE-')));
  });

  test('skips zero quantities and refuses an empty cart', () {
    expect(
      cartPermalink([line(variantId: 11, quantity: 0), line(variantId: 22, quantity: 3)]),
      'https://www.teexpress.co.uk/cart/22:3',
    );
    expect(() => cartPermalink(const []), throwsStateError);
    expect(() => cartPermalink([line(variantId: 11, quantity: 0)]), throwsStateError);
    expect(() => cartPermalink([line(variantId: 0, quantity: 1)]), throwsArgumentError);
  });

  test('keeps the public shop origin even when a caller passes another host', () {
    expect(
      cartPermalink([line(variantId: 7)], origin: 'https://example.test/'),
      'https://example.test/cart/7:1',
    );
  });

  test('cart merges the same variant, caps quantity and persists', () {
    var cart = Cart.empty.add(line(variantId: 11, quantity: 1, price: 10));
    cart = cart.add(line(variantId: 11, quantity: 2, price: 10));
    cart = cart.add(line(variantId: 22, quantity: 1, price: 5));
    expect(cart.count, 4);
    expect(cart.subtotal, 35);
    expect(cartPermalinkFor(cart), 'https://www.teexpress.co.uk/cart/11:3,22:1');

    cart = cart.setQuantity(11, 0);
    expect(cart.lines.map((item) => item.variantId), [22]);

    cart = cart.add(line(variantId: 22, quantity: 200));
    expect(cart.lines.single.quantity, Cart.maxQuantity);

    final restored = Cart.fromJson(cart.toJson());
    expect(restored.lines.single.variantId, 22);
    expect(restored.lines.single.quantity, Cart.maxQuantity);
    expect(cartPermalinkFor(restored), cartPermalinkFor(cart));
  });

  test('default title is not shown as a variant label', () {
    const plain = CartLine(
      variantId: 1,
      productId: 2,
      title: 'Cap',
      variantTitle: 'Default Title',
      price: 5.5,
      quantity: 1,
    );
    expect(plain.variantLabel, isEmpty);
    expect(formatGbp(plain.lineTotal), '£5.50');
  });
}
