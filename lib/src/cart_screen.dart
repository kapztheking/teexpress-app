import 'package:material_ui/material_ui.dart';

import 'collection_screen.dart';
import 'links.dart';
import 'models.dart';
import 'scope.dart';
import 'theme.dart';
import 'widgets.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = ShopScope.of(context);
    final cart = store.cart;
    return Scaffold(
      backgroundColor: Brand.paper,
      appBar: AppBar(
        title: const Text('Cart'),
        automaticallyImplyLeading: false,
      ),
      body: cart.isEmpty
          ? StatusMessage(
              title: 'Your cart is empty',
              message: 'Tees, hoodies and sweatshirts you add will stay on this phone.',
              icon: Icons.shopping_bag_outlined,
              actionLabel: 'Browse t-shirts',
              onAction: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const CollectionScreen(handle: 't-shirts', title: 'T-shirts'),
                  ),
                );
              },
            )
          : Column(
              children: [
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    itemCount: cart.lines.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final line = cart.lines[index];
                      return _CartRow(
                        line: line,
                        onQuantity: (quantity) => store.setQuantity(line.variantId, quantity),
                        onRemove: () => store.removeFromCart(line.variantId),
                      );
                    },
                  ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                  decoration: const BoxDecoration(
                    color: Brand.card,
                    border: Border(top: BorderSide(color: Brand.line)),
                  ),
                  child: SafeArea(
                    top: false,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            const Text('Subtotal', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                            const Spacer(),
                            Text(
                              formatGbp(cart.subtotal),
                              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Shipping and payment are confirmed on the Tee Xpress website.',
                          style: TextStyle(color: Brand.muted, fontSize: 13, height: 1.3),
                        ),
                        const SizedBox(height: 12),
                        PrimaryButton(
                          label: 'Checkout',
                          onPressed: () => openCheckout(context, cart),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _CartRow extends StatelessWidget {
  const _CartRow({required this.line, required this.onQuantity, required this.onRemove});

  final CartLine line;
  final ValueChanged<int> onQuantity;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Brand.card,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(width: 84, height: 84, child: RemoteImage(url: line.imageUrl, memWidth: 300)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(line.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                  if (line.variantLabel.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(line.variantLabel, style: const TextStyle(color: Brand.muted, fontSize: 13)),
                  ],
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      QuantityStepper(quantity: line.quantity, onChanged: onQuantity),
                      const Spacer(),
                      Text(formatGbp(line.lineTotal), style: const TextStyle(fontWeight: FontWeight.w700)),
                    ],
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Remove',
              onPressed: onRemove,
              icon: const Icon(Icons.close, size: 18),
            ),
          ],
        ),
      ),
    );
  }
}
