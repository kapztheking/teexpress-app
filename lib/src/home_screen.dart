import 'package:material_ui/material_ui.dart';

import 'collection_screen.dart';
import 'models.dart';
import 'product_screen.dart';
import 'scope.dart';
import 'theme.dart';
import 'widgets.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = ShopScope.of(context);
    final snapshot = store.home;
    return Scaffold(
      backgroundColor: Brand.paper,
      body: RefreshIndicator(
        color: Brand.red,
        onRefresh: store.refreshHome,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(child: _Header(count: store.cart.count)),
            if (snapshot?.offline == true) const SliverToBoxAdapter(child: OfflineBanner()),
            if (store.homeLoading && snapshot == null)
              const SliverFillRemaining(hasScrollBody: false, child: Center(child: CircularProgressIndicator(color: Brand.red)))
            else if (store.homeError != null && snapshot == null)
              SliverFillRemaining(
                hasScrollBody: false,
                child: StatusMessage(
                  title: 'Shop unavailable',
                  message: store.homeError!,
                  icon: Icons.cloud_off_outlined,
                  actionLabel: 'Try again',
                  onAction: store.refreshHome,
                ),
              )
            else if (snapshot != null) ...[
              SliverToBoxAdapter(child: _Hero(product: snapshot.newArrivals.isEmpty ? null : snapshot.newArrivals.first)),
              if (snapshot.newArrivals.isNotEmpty)
                SliverToBoxAdapter(
                  child: _ProductRail(
                    title: 'New arrivals',
                    action: 'See all',
                    products: snapshot.newArrivals,
                    onAction: () => _openCollection(context, 'new-arrivals', 'New arrivals'),
                  ),
                ),
              if (snapshot.bestSellers.isNotEmpty)
                SliverToBoxAdapter(
                  child: _ProductRail(
                    title: 'Best sellers',
                    products: snapshot.bestSellers,
                    onAction: () => _openCollection(context, 'best-sellers', 'Best sellers'),
                    action: 'See all',
                  ),
                ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text('Collections', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
                      ),
                      TextButton(
                        onPressed: () => _openCollection(context, null, 'All products'),
                        child: const Text('All products'),
                      ),
                    ],
                  ),
                ),
              ),
              if (snapshot.collections.isEmpty)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('No collections to show yet.', style: TextStyle(color: Brand.muted)),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                  sliver: SliverGrid(
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 1.05,
                    ),
                    delegate: SliverChildBuilderDelegate((context, index) {
                      final collection = snapshot.collections[index];
                      return _CollectionTile(
                        collection: collection,
                        onTap: () => _openCollection(context, collection.handle, collection.title),
                      );
                    }, childCount: snapshot.collections.length),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  void _openCollection(BuildContext context, String? handle, String title) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => CollectionScreen(handle: handle, title: title)),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Brand.card,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 6),
          child: Row(
            children: [
              const ShopLogo(height: 32),
              const Spacer(),
              IconButton(
                tooltip: 'Cart',
                onPressed: () => ShopScope.of(context).goToTab(1),
                icon: Badge(
                  isLabelVisible: count > 0,
                  backgroundColor: Brand.red,
                  label: Text(count > 99 ? '99+' : '$count'),
                  child: const Icon(Icons.shopping_bag_outlined),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.product});

  final Product? product;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: SizedBox(
          height: 292,
          child: Stack(
            fit: StackFit.expand,
            children: [
              const ColoredBox(color: Brand.ink),
              if (product?.imageUrl != null)
                Positioned(
                  right: 0,
                  top: 0,
                  bottom: 0,
                  width: 150,
                  child: RemoteImage(url: product!.imageUrl, memWidth: 600),
                ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [Color(0xF0141414), Color(0xCC141414), Color(0x00141414)],
                    stops: [0, 0.62, 1],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(color: Brand.red, borderRadius: BorderRadius.circular(999)),
                      child: const Text(
                        'CUSTOM PRINTING',
                        style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.6),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Custom tees\n& hoodies',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        height: 1.02,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.8,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Upload a logo or add text.\nNo minimum order. Printed in Leicester.',
                      style: TextStyle(color: Color(0xFFE7E2DA), fontSize: 14, height: 1.35),
                    ),
                    const Spacer(),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        FilledButton(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const CollectionScreen(handle: 'new-arrivals', title: 'New arrivals'),
                              ),
                            );
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: Brand.red,
                            foregroundColor: Colors.white,
                            visualDensity: VisualDensity.compact,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          child: const Text('Shop new arrivals'),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          decoration: BoxDecoration(
                            color: const Color(0x33FFFFFF),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Text(
                            '3–5 day turnaround',
                            style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProductRail extends StatelessWidget {
  const _ProductRail({
    required this.title,
    required this.products,
    this.action,
    this.onAction,
  });

  final String title;
  final List<Product> products;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final shown = products.length > 12 ? products.sublist(0, 12) : products;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 8, 10),
          child: Row(
            children: [
              Expanded(child: Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700))),
              if (action != null)
                TextButton(onPressed: onAction, child: Text(action!)),
            ],
          ),
        ),
        SizedBox(
          height: 248,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: shown.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final product = shown[index];
              return ProductCard(
                product: product,
                width: 160,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => ProductScreen(product: product)),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class _CollectionTile extends StatelessWidget {
  const _CollectionTile({required this.collection, required this.onTap});

  final ShopCollection collection;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Brand.ink,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (collection.imageUrl != null) RemoteImage(url: collection.imageUrl, memWidth: 600),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x22141414), Color(0xE6141414)],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    collection.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16, height: 1.15),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${collection.productsCount} products',
                    style: const TextStyle(color: Color(0xFFD9D3CB), fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
