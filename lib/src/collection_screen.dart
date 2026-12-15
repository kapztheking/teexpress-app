import 'package:material_ui/material_ui.dart';

import 'models.dart';
import 'product_screen.dart';
import 'scope.dart';
import 'theme.dart';
import 'widgets.dart';

class CollectionScreen extends StatefulWidget {
  const CollectionScreen({required this.title, this.handle, this.initialQuery = '', super.key});

  final String? handle;
  final String title;
  final String initialQuery;

  @override
  State<CollectionScreen> createState() => _CollectionScreenState();
}

class _CollectionScreenState extends State<CollectionScreen> {
  late final TextEditingController _search;
  ProductFilter _filter = const ProductFilter();

  @override
  void initState() {
    super.initState();
    _search = TextEditingController(text: widget.initialQuery);
    _filter = ProductFilter(query: widget.initialQuery);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ShopScope.of(context).loadCollection(widget.handle);
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = ShopScope.of(context);
    final snapshot = store.collectionState(widget.handle);
    final products = snapshot?.products ?? const <Product>[];
    final visible = _filter.apply(products);
    final types = frequentProductTypes(products);

    return Scaffold(
      backgroundColor: Brand.paper,
      appBar: AppBar(title: Text(widget.title)),
      body: RefreshIndicator(
        color: Brand.red,
        onRefresh: () => store.loadCollection(widget.handle, refresh: true),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            if (snapshot?.offline == true) const SliverToBoxAdapter(child: OfflineBanner()),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: TextField(
                  controller: _search,
                  textInputAction: TextInputAction.search,
                  onChanged: (value) => setState(() => _filter = _filter.copyWith(query: value)),
                  decoration: InputDecoration(
                    hintText: 'Search this collection',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _search.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear',
                            onPressed: () {
                              _search.clear();
                              setState(() => _filter = _filter.copyWith(query: ''));
                            },
                            icon: const Icon(Icons.close),
                          ),
                    filled: true,
                    fillColor: Brand.card,
                    contentPadding: const EdgeInsets.symmetric(vertical: 0),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: Brand.line),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: Brand.line),
                    ),
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 46,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    _SortButton(
                      sort: _filter.sort,
                      onSelected: (sort) => setState(() => _filter = _filter.copyWith(sort: sort)),
                    ),
                    const SizedBox(width: 8),
                    FilterChip(
                      label: const Text('In stock'),
                      selected: _filter.inStockOnly,
                      onSelected: (value) => setState(() => _filter = _filter.copyWith(inStockOnly: value)),
                    ),
                    for (final type in types) ...[
                      const SizedBox(width: 8),
                      FilterChip(
                        label: Text(type),
                        selected: _filter.productType == type,
                        onSelected: (value) => setState(() {
                          _filter = value
                              ? _filter.copyWith(productType: type)
                              : _filter.copyWith(clearProductType: true);
                        }),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (snapshot == null || snapshot.loading)
              const SliverFillRemaining(hasScrollBody: false, child: LoadingGrid())
            else if (snapshot.error != null && products.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: StatusMessage(
                  title: 'Could not load products',
                  message: snapshot.error!,
                  icon: Icons.cloud_off_outlined,
                  actionLabel: 'Try again',
                  onAction: () => store.loadCollection(widget.handle, refresh: true),
                ),
              )
            else if (visible.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: StatusMessage(
                  title: 'Nothing matches',
                  message: 'Try another search, or clear the filters.',
                  icon: Icons.search_off,
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 14,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.62,
                  ),
                  delegate: SliverChildBuilderDelegate((context, index) {
                    final product = visible[index];
                    return ProductCard(
                      product: product,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(builder: (_) => ProductScreen(product: product)),
                        );
                      },
                    );
                  }, childCount: visible.length),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SortButton extends StatelessWidget {
  const _SortButton({required this.sort, required this.onSelected});

  final ProductSort sort;
  final ValueChanged<ProductSort> onSelected;

  static const labels = {
    ProductSort.featured: 'Featured',
    ProductSort.newest: 'Newest',
    ProductSort.priceLow: 'Price: low',
    ProductSort.priceHigh: 'Price: high',
    ProductSort.name: 'Name',
  };

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<ProductSort>(
      initialValue: sort,
      onSelected: onSelected,
      itemBuilder: (context) => [
        for (final entry in labels.entries)
          PopupMenuItem(value: entry.key, child: Text(entry.value)),
      ],
      child: Chip(
        avatar: const Icon(Icons.swap_vert, size: 18),
        label: Text(labels[sort] ?? 'Sort'),
      ),
    );
  }
}
