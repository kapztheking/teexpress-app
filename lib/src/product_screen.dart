import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';

import 'links.dart';
import 'models.dart';
import 'scope.dart';
import 'theme.dart';
import 'widgets.dart';

class ProductScreen extends StatefulWidget {
  const ProductScreen({required this.product, super.key});

  final Product product;

  @override
  State<ProductScreen> createState() => _ProductScreenState();
}

class _ProductScreenState extends State<ProductScreen> {
  late final PageController _pages;
  String? _primary;
  String? _secondary;
  int _quantity = 1;
  int _page = 0;

  Product get product => widget.product;

  @override
  void initState() {
    super.initState();
    final variant = product.firstAvailable;
    _primary = product.valueOn(variant, product.primaryOption);
    _secondary = product.valueOn(variant, product.secondaryOption);
    _page = product.imageIndexFor(product.variantMatching(_primary, _secondary));
    _pages = PageController(initialPage: _page);
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Variant? get _selected => product.variantMatching(_primary, _secondary);

  void _selectPrimary(String value) {
    final secondaryOption = product.secondaryOption;
    var secondary = _secondary;
    if (secondaryOption != null &&
        (secondary == null || !product.isValueAvailable(secondaryOption, secondary, other: value))) {
      secondary = product.firstAvailableValue(secondaryOption, other: value);
    }
    setState(() {
      _primary = value;
      _secondary = secondary;
    });
    _jumpToSelection();
  }

  void _selectSecondary(String value) {
    setState(() => _secondary = value);
    _jumpToSelection();
  }

  void _jumpToSelection() {
    final index = product.imageIndexFor(product.variantMatching(_primary, _secondary));
    if (index == _page || !_pages.hasClients) return;
    _pages.animateToPage(index, duration: const Duration(milliseconds: 240), curve: Curves.easeOut);
  }

  Future<void> _add() async {
    final selected = _selected;
    if (selected == null || !selected.available) return;
    await ShopScope.of(context).addToCart(
      CartLine(
        variantId: selected.id,
        productId: product.id,
        title: product.title,
        variantTitle: selected.title,
        price: selected.price,
        quantity: _quantity,
        imageUrl: product.imageUrlFor(selected),
      ),
    );
    if (!mounted) return;
    HapticFeedback.lightImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Added ${product.title}'),
        action: SnackBarAction(
          label: 'View cart',
          onPressed: () {
            ShopScope.of(context).goToTab(1);
            Navigator.of(context).popUntil((route) => route.isFirst);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final selected = _selected;
    final canAdd = selected != null && selected.available;
    final primary = product.primaryOption;
    final secondary = product.secondaryOption;

    return Scaffold(
      backgroundColor: Brand.paper,
      appBar: AppBar(title: const Text('Tee Xpress')),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(bottom: 20),
              children: [
                AspectRatio(
                  aspectRatio: 1,
                  child: ColoredBox(
                    color: const Color(0xFFECE7DF),
                    child: product.images.isEmpty
                        ? const ImageFallback()
                        : Stack(
                            children: [
                              PageView.builder(
                                controller: _pages,
                                itemCount: product.images.length,
                                onPageChanged: (index) => setState(() => _page = index),
                                itemBuilder: (context, index) => RemoteImage(
                                  url: product.images[index].src,
                                  memWidth: 1200,
                                  fit: BoxFit.contain,
                                ),
                              ),
                              if (product.images.length > 1)
                                Positioned(
                                  left: 0,
                                  right: 0,
                                  bottom: 12,
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      for (var i = 0; i < product.images.length && i < 8; i++)
                                        Container(
                                          width: i == _page ? 16 : 6,
                                          height: 6,
                                          margin: const EdgeInsets.symmetric(horizontal: 3),
                                          decoration: BoxDecoration(
                                            color: i == _page ? Brand.ink : Colors.white,
                                            borderRadius: BorderRadius.circular(99),
                                            border: Border.all(color: Brand.ink),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (product.vendor.isNotEmpty)
                        Text(product.vendor, style: const TextStyle(color: Brand.muted, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      Text(
                        product.title,
                        style: const TextStyle(fontSize: 26, height: 1.15, fontWeight: FontWeight.w700, letterSpacing: -0.4),
                      ),
                      const SizedBox(height: 8),
                      PriceBlock(
                        price: selected?.price ?? product.minPrice,
                        compareAt: selected?.onSale == true ? selected?.compareAtPrice : null,
                        from: selected == null && (product.maxPrice - product.minPrice).abs() > 0.001,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        canAdd ? 'In stock' : 'Sold out',
                        style: TextStyle(
                          color: canAdd ? Brand.ok : Brand.red,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (primary != null) ...[
                        const SizedBox(height: 18),
                        Text(primary.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final value in primary.values)
                              OptionChip(
                                label: value,
                                selected: _primary == value,
                                available: product.isValueAvailable(primary, value),
                                swatch: swatchFor(value),
                                onTap: () => _selectPrimary(value),
                              ),
                          ],
                        ),
                      ],
                      if (secondary != null) ...[
                        const SizedBox(height: 18),
                        Text(secondary.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final value in secondary.values)
                              OptionChip(
                                label: value,
                                selected: _secondary == value,
                                available: product.isValueAvailable(secondary, value, other: _primary),
                                onTap: () => _selectSecondary(value),
                              ),
                          ],
                        ),
                      ],
                      if (product.bodyHtml.trim().isNotEmpty) ...[
                        const SizedBox(height: 22),
                        const Text('Details', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 8),
                        HtmlWidget(
                          product.bodyHtml,
                          textStyle: const TextStyle(fontSize: 15, height: 1.45, color: Brand.ink, fontFamily: 'Outfit'),
                          onTapUrl: (url) {
                            openInApp(url);
                            return true;
                          },
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            decoration: const BoxDecoration(
              color: Brand.card,
              border: Border(top: BorderSide(color: Brand.line)),
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  QuantityStepper(quantity: _quantity, onChanged: (value) => setState(() => _quantity = value)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: PrimaryButton(
                      label: canAdd ? 'Add to cart' : 'Sold out',
                      onPressed: canAdd ? _add : null,
                    ),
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
