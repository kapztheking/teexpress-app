import 'dart:convert';

/// Public shop origin used for checkout. Independent of any local data proxy.
const shopOrigin = 'https://www.teexpress.co.uk';

const contactPageUrl = 'https://www.teexpress.co.uk/pages/contact';

const featuredCollectionHandles = <String>[
  't-shirts',
  'hoodies',
  'sweats',
  'caps',
  'dri-fit',
  'mens',
  'kids',
  'christmas',
  'humour',
  'gaming',
  'new-arrivals',
  'best-sellers',
];

String formatGbp(double amount) => '£${amount.toStringAsFixed(2)}';

String sizedImage(String url, int width) {
  final uri = Uri.tryParse(url);
  if (uri == null || !uri.hasScheme) return url;
  final host = uri.host.toLowerCase();
  if (!host.contains('shopify') && !host.contains('teexpress')) return url;
  final params = Map<String, String>.from(uri.queryParameters);
  params['width'] = '$width';
  return uri.replace(queryParameters: params).toString();
}

int? asInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}

double? asMoney(dynamic value) {
  if (value is num) return value.toDouble();
  if (value is String && value.trim().isNotEmpty) return double.tryParse(value);
  return null;
}

String normalizeAssetUrl(String src) {
  if (src.startsWith('//')) return 'https:$src';
  return src;
}

List<String> asTags(dynamic value) {
  if (value is List) {
    return value.map((item) => '$item'.trim()).where((item) => item.isNotEmpty).toList();
  }
  if (value is String) {
    return value.split(',').map((item) => item.trim()).where((item) => item.isNotEmpty).toList();
  }
  return const [];
}

bool isColorOption(String name) {
  final lower = name.toLowerCase();
  return lower.contains('color') || lower.contains('colour');
}

bool isSizeOption(String name) => name.toLowerCase().contains('size');

class ProductImage {
  const ProductImage({required this.id, required this.src, this.variantIds = const []});

  final int id;
  final String src;
  final List<int> variantIds;
}

class ProductOption {
  const ProductOption({required this.name, required this.position, required this.values});

  final String name;
  final int position;
  final List<String> values;
}

class Variant {
  const Variant({
    required this.id,
    required this.title,
    required this.price,
    required this.available,
    this.option1,
    this.option2,
    this.option3,
    this.compareAtPrice,
    this.sku,
    this.featuredImage,
  });

  final int id;
  final String title;
  final String? option1;
  final String? option2;
  final String? option3;
  final double price;
  final double? compareAtPrice;
  final bool available;
  final String? sku;
  final String? featuredImage;

  bool get onSale => compareAtPrice != null && compareAtPrice! > price + 0.001;

  String? optionValue(int position) {
    switch (position) {
      case 1:
        return option1;
      case 2:
        return option2;
      case 3:
        return option3;
      default:
        return null;
    }
  }
}

class Product {
  const Product({
    required this.id,
    required this.title,
    required this.handle,
    required this.vendor,
    required this.productType,
    required this.bodyHtml,
    required this.tags,
    required this.options,
    required this.variants,
    required this.images,
    this.createdAt,
    this.publishedAt,
  });

  final int id;
  final String title;
  final String handle;
  final String vendor;
  final String productType;
  final String bodyHtml;
  final List<String> tags;
  final List<ProductOption> options;
  final List<Variant> variants;
  final List<ProductImage> images;
  final DateTime? createdAt;
  final DateTime? publishedAt;

  bool get inStock => variants.any((variant) => variant.available);

  bool get isSimple {
    if (options.isEmpty) return true;
    if (options.length == 1 && options.first.name.toLowerCase() == 'title') return true;
    return variants.length == 1 && variants.first.title == 'Default Title';
  }

  ProductOption? get colorOption {
    for (final option in options) {
      if (isColorOption(option.name)) return option;
    }
    return null;
  }

  ProductOption? get sizeOption {
    for (final option in options) {
      if (isSizeOption(option.name)) return option;
    }
    return null;
  }

  /// The first picker (usually colour) and the second (usually size).
  (ProductOption?, ProductOption?) get pickers {
    if (isSimple) return (null, null);
    final color = colorOption;
    final size = sizeOption;
    if (color != null || size != null) return (color, size);
    return (options.isNotEmpty ? options.first : null, options.length > 1 ? options[1] : null);
  }

  ProductOption? get primaryOption => pickers.$1;

  ProductOption? get secondaryOption => pickers.$2;

  double get minPrice {
    if (variants.isEmpty) return 0;
    return variants.map((variant) => variant.price).reduce((a, b) => a < b ? a : b);
  }

  double get maxPrice {
    if (variants.isEmpty) return 0;
    return variants.map((variant) => variant.price).reduce((a, b) => a > b ? a : b);
  }

  Variant? get leadVariant {
    Variant? cheapestAvailable;
    Variant? cheapest;
    for (final variant in variants) {
      if (cheapest == null || variant.price < cheapest.price) cheapest = variant;
      if (!variant.available) continue;
      if (cheapestAvailable == null || variant.price < cheapestAvailable.price) {
        cheapestAvailable = variant;
      }
    }
    return cheapestAvailable ?? cheapest;
  }

  Variant? get firstAvailable {
    for (final variant in variants) {
      if (variant.available) return variant;
    }
    return variants.isEmpty ? null : variants.first;
  }

  String? imageUrlFor(Variant? variant) {
    if (variant?.featuredImage != null) return variant!.featuredImage;
    if (variant != null) {
      for (final image in images) {
        if (image.variantIds.contains(variant.id)) return image.src;
      }
    }
    return images.isEmpty ? null : images.first.src;
  }

  String? get imageUrl => imageUrlFor(leadVariant);

  int imageIndexFor(Variant? variant) {
    final url = imageUrlFor(variant);
    if (url == null) return 0;
    for (var i = 0; i < images.length; i++) {
      if (images[i].src == url) return i;
    }
    return 0;
  }

  String? valueOn(Variant? variant, ProductOption? option) {
    if (variant == null || option == null) return null;
    return variant.optionValue(option.position);
  }

  Variant? variantMatching(String? primary, String? secondary) {
    final primaryOption = this.primaryOption;
    final secondaryOption = this.secondaryOption;
    for (final variant in variants) {
      if (primaryOption != null && variant.optionValue(primaryOption.position) != primary) continue;
      if (secondaryOption != null && variant.optionValue(secondaryOption.position) != secondary) {
        continue;
      }
      return variant;
    }
    return null;
  }

  bool isValueAvailable(ProductOption option, String value, {String? other}) {
    final primary = primaryOption;
    final secondary = secondaryOption;
    final otherOption = identical(option, primary) ? secondary : primary;
    for (final variant in variants) {
      if (variant.optionValue(option.position) != value) continue;
      if (otherOption != null && other != null && variant.optionValue(otherOption.position) != other) {
        continue;
      }
      if (variant.available) return true;
    }
    return false;
  }

  String? firstAvailableValue(ProductOption option, {String? other}) {
    for (final value in option.values) {
      if (isValueAvailable(option, value, other: other)) return value;
    }
    return option.values.isEmpty ? null : option.values.first;
  }

  String priceLabelFor(Variant? selected) {
    if (selected != null) return formatGbp(selected.price);
    if (variants.isEmpty) return formatGbp(0);
    if ((maxPrice - minPrice).abs() < 0.001) return formatGbp(minPrice);
    return 'From ${formatGbp(minPrice)}';
  }

  DateTime? get sortDate => publishedAt ?? createdAt;
}

class ShopCollection {
  const ShopCollection({
    required this.id,
    required this.title,
    required this.handle,
    required this.productsCount,
    this.imageUrl,
    this.bodyHtml = '',
  });

  final int id;
  final String title;
  final String handle;
  final int productsCount;
  final String? imageUrl;
  final String bodyHtml;
}

Product? parseProductMap(Map<String, dynamic> json) {
  final id = asInt(json['id']);
  final title = json['title'];
  if (id == null || title is! String || title.trim().isEmpty) return null;

  final options = <ProductOption>[];
  final rawOptions = json['options'];
  if (rawOptions is List) {
    for (var i = 0; i < rawOptions.length; i++) {
      final item = rawOptions[i];
      if (item is! Map) continue;
      final name = item['name'];
      if (name is! String || name.isEmpty) continue;
      final values = <String>[];
      final rawValues = item['values'];
      if (rawValues is List) {
        for (final value in rawValues) {
          final text = '$value'.trim();
          if (text.isNotEmpty) values.add(text);
        }
      }
      options.add(
        ProductOption(name: name, position: asInt(item['position']) ?? (i + 1), values: values),
      );
    }
  }

  final variants = <Variant>[];
  final rawVariants = json['variants'];
  if (rawVariants is List) {
    for (final item in rawVariants) {
      if (item is! Map) continue;
      final variantId = asInt(item['id']);
      final price = asMoney(item['price']);
      if (variantId == null || price == null) continue;
      String? featured;
      final featuredImage = item['featured_image'];
      if (featuredImage is Map && featuredImage['src'] is String) {
        featured = normalizeAssetUrl(featuredImage['src'] as String);
      }
      variants.add(
        Variant(
          id: variantId,
          title: item['title'] is String ? item['title'] as String : '',
          option1: item['option1'] is String ? item['option1'] as String : null,
          option2: item['option2'] is String ? item['option2'] as String : null,
          option3: item['option3'] is String ? item['option3'] as String : null,
          price: price,
          compareAtPrice: asMoney(item['compare_at_price']),
          available: item['available'] == true,
          sku: item['sku'] is String ? item['sku'] as String : null,
          featuredImage: featured,
        ),
      );
    }
  }

  final images = <ProductImage>[];
  final rawImages = json['images'];
  if (rawImages is List) {
    for (final item in rawImages) {
      if (item is! Map || item['src'] is! String || (item['src'] as String).isEmpty) continue;
      final ids = <int>[];
      final rawIds = item['variant_ids'];
      if (rawIds is List) {
        for (final rawId in rawIds) {
          final parsed = asInt(rawId);
          if (parsed != null) ids.add(parsed);
        }
      }
      images.add(
        ProductImage(
          id: asInt(item['id']) ?? 0,
          src: normalizeAssetUrl(item['src'] as String),
          variantIds: ids,
        ),
      );
    }
  }

  return Product(
    id: id,
    title: title.trim(),
    handle: json['handle'] is String ? json['handle'] as String : '',
    vendor: json['vendor'] is String ? json['vendor'] as String : '',
    productType: json['product_type'] is String ? json['product_type'] as String : '',
    bodyHtml: json['body_html'] is String ? json['body_html'] as String : '',
    tags: asTags(json['tags']),
    options: options,
    variants: variants,
    images: images,
    createdAt: json['created_at'] is String ? DateTime.tryParse(json['created_at'] as String) : null,
    publishedAt: json['published_at'] is String ? DateTime.tryParse(json['published_at'] as String) : null,
  );
}

List<Product> parseProductsDocument(String body) {
  final decoded = jsonDecode(body);
  if (decoded is! Map) {
    throw const FormatException('Product feed was not a JSON object');
  }
  final raw = decoded['products'];
  if (raw is! List) return const [];
  final products = <Product>[];
  for (final item in raw) {
    if (item is! Map) continue;
    final product = parseProductMap(Map<String, dynamic>.from(item));
    if (product != null) products.add(product);
  }
  return products;
}

ShopCollection? parseCollectionMap(Map<String, dynamic> json) {
  final id = asInt(json['id']);
  final title = json['title'];
  final handle = json['handle'];
  if (id == null || title is! String || handle is! String || handle.isEmpty) return null;
  String? imageUrl;
  final image = json['image'];
  if (image is Map && image['src'] is String && (image['src'] as String).isNotEmpty) {
    imageUrl = normalizeAssetUrl(image['src'] as String);
  }
  return ShopCollection(
    id: id,
    title: title.trim(),
    handle: handle,
    productsCount: asInt(json['products_count']) ?? 0,
    imageUrl: imageUrl,
    bodyHtml: json['body_html'] is String ? json['body_html'] as String : '',
  );
}

List<ShopCollection> parseCollectionsDocument(String body) {
  final decoded = jsonDecode(body);
  if (decoded is! Map) {
    throw const FormatException('Collection feed was not a JSON object');
  }
  final raw = decoded['collections'];
  if (raw is! List) return const [];
  final collections = <ShopCollection>[];
  for (final item in raw) {
    if (item is! Map) continue;
    final collection = parseCollectionMap(Map<String, dynamic>.from(item));
    if (collection != null) collections.add(collection);
  }
  return collections;
}

int _collectionRank(ShopCollection collection) {
  final index = featuredCollectionHandles.indexOf(collection.handle);
  return index < 0 ? 1000 : index;
}

List<ShopCollection> collectionsForHome(List<ShopCollection> collections) {
  final visible = collections.where((collection) => collection.productsCount > 0).toList();
  visible.sort((a, b) {
    final rank = _collectionRank(a).compareTo(_collectionRank(b));
    if (rank != 0) return rank;
    return a.title.toLowerCase().compareTo(b.title.toLowerCase());
  });
  return visible;
}

enum ProductSort { featured, priceLow, priceHigh, name, newest }

class ProductFilter {
  const ProductFilter({
    this.query = '',
    this.sort = ProductSort.featured,
    this.inStockOnly = false,
    this.productType,
  });

  final String query;
  final ProductSort sort;
  final bool inStockOnly;
  final String? productType;

  ProductFilter copyWith({
    String? query,
    ProductSort? sort,
    bool? inStockOnly,
    String? productType,
    bool clearProductType = false,
  }) {
    return ProductFilter(
      query: query ?? this.query,
      sort: sort ?? this.sort,
      inStockOnly: inStockOnly ?? this.inStockOnly,
      productType: clearProductType ? null : (productType ?? this.productType),
    );
  }

  bool matches(Product product) {
    if (inStockOnly && !product.inStock) return false;
    final type = productType;
    if (type != null && type.isNotEmpty && product.productType != type) return false;
    final needle = query.trim().toLowerCase();
    if (needle.isEmpty) return true;
    final haystack = [
      product.title,
      product.vendor,
      product.productType,
      product.handle,
      ...product.tags,
    ].join(' ').toLowerCase();
    return needle.split(RegExp(r'\s+')).every(haystack.contains);
  }

  List<Product> apply(List<Product> source) {
    final filtered = source.where(matches).toList();
    if (sort == ProductSort.priceLow) {
      filtered.sort((a, b) => a.minPrice.compareTo(b.minPrice));
    } else if (sort == ProductSort.priceHigh) {
      filtered.sort((a, b) => b.minPrice.compareTo(a.minPrice));
    } else if (sort == ProductSort.name) {
      filtered.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    } else if (sort == ProductSort.newest) {
      filtered.sort((a, b) {
        final left = a.sortDate;
        final right = b.sortDate;
        if (left == null && right == null) return 0;
        if (left == null) return 1;
        if (right == null) return -1;
        return right.compareTo(left);
      });
    }
    return filtered;
  }
}

List<String> frequentProductTypes(List<Product> products, {int limit = 8}) {
  final counts = <String, int>{};
  for (final product in products) {
    final type = product.productType.trim();
    if (type.isEmpty) continue;
    counts[type] = (counts[type] ?? 0) + 1;
  }
  final types = counts.keys.toList()
    ..sort((a, b) {
      final byCount = counts[b]!.compareTo(counts[a]!);
      if (byCount != 0) return byCount;
      return a.compareTo(b);
    });
  if (types.length <= limit) return types;
  return types.sublist(0, limit);
}

class CartLine {
  const CartLine({
    required this.variantId,
    required this.productId,
    required this.title,
    required this.variantTitle,
    required this.price,
    required this.quantity,
    this.imageUrl,
  });

  final int variantId;
  final int productId;
  final String title;
  final String variantTitle;
  final double price;
  final int quantity;
  final String? imageUrl;

  double get lineTotal => price * quantity;

  String get variantLabel {
    final label = variantTitle.trim();
    if (label.isEmpty || label == 'Default Title') return '';
    return label;
  }

  CartLine copyWith({int? quantity}) {
    return CartLine(
      variantId: variantId,
      productId: productId,
      title: title,
      variantTitle: variantTitle,
      price: price,
      quantity: quantity ?? this.quantity,
      imageUrl: imageUrl,
    );
  }

  Map<String, dynamic> toJson() => {
    'variantId': variantId,
    'productId': productId,
    'title': title,
    'variantTitle': variantTitle,
    'price': price,
    'quantity': quantity,
    'imageUrl': imageUrl,
  };

  static CartLine? fromJson(Map<String, dynamic> json) {
    final variantId = asInt(json['variantId']);
    final productId = asInt(json['productId']);
    final price = asMoney(json['price']);
    final quantity = asInt(json['quantity']);
    if (variantId == null || productId == null || price == null || quantity == null || quantity <= 0) {
      return null;
    }
    return CartLine(
      variantId: variantId,
      productId: productId,
      title: json['title'] is String ? json['title'] as String : '',
      variantTitle: json['variantTitle'] is String ? json['variantTitle'] as String : '',
      price: price,
      quantity: quantity,
      imageUrl: json['imageUrl'] is String ? json['imageUrl'] as String : null,
    );
  }
}

class Cart {
  const Cart([this.lines = const []]);

  final List<CartLine> lines;

  static const empty = Cart();
  static const maxQuantity = 99;

  int get count => lines.fold(0, (sum, line) => sum + line.quantity);

  double get subtotal => lines.fold(0, (sum, line) => sum + line.lineTotal);

  bool get isEmpty => lines.isEmpty;

  Cart add(CartLine incoming) {
    if (incoming.quantity <= 0) return this;
    final next = [...lines];
    final index = next.indexWhere((line) => line.variantId == incoming.variantId);
    if (index >= 0) {
      final merged = next[index].quantity + incoming.quantity;
      next[index] = next[index].copyWith(quantity: merged > maxQuantity ? maxQuantity : merged);
    } else {
      final quantity = incoming.quantity > maxQuantity ? maxQuantity : incoming.quantity;
      next.add(incoming.copyWith(quantity: quantity));
    }
    return Cart(next);
  }

  Cart setQuantity(int variantId, int quantity) {
    final next = <CartLine>[];
    for (final line in lines) {
      if (line.variantId != variantId) {
        next.add(line);
        continue;
      }
      if (quantity <= 0) continue;
      next.add(line.copyWith(quantity: quantity > maxQuantity ? maxQuantity : quantity));
    }
    return Cart(next);
  }

  Cart remove(int variantId) => Cart(lines.where((line) => line.variantId != variantId).toList());

  Map<String, dynamic> toJson() => {'lines': lines.map((line) => line.toJson()).toList()};

  static Cart fromJson(Map<String, dynamic> json) {
    final raw = json['lines'];
    if (raw is! List) return Cart.empty;
    final lines = <CartLine>[];
    for (final item in raw) {
      if (item is! Map) continue;
      final line = CartLine.fromJson(Map<String, dynamic>.from(item));
      if (line != null) lines.add(line);
    }
    return Cart(lines);
  }
}

/// Shopify cart permalink: `/cart/<variantId>:<qty>,<variantId>:<qty>`.
String cartPermalink(List<CartLine> lines, {String origin = shopOrigin}) {
  final parts = <String>[];
  for (final line in lines) {
    if (line.quantity <= 0) continue;
    if (line.variantId <= 0) {
      throw ArgumentError('Cart line is missing a variant id');
    }
    parts.add('${line.variantId}:${line.quantity}');
  }
  if (parts.isEmpty) {
    throw StateError('Cannot build a checkout link for an empty cart');
  }
  final base = origin.endsWith('/') ? origin.substring(0, origin.length - 1) : origin;
  return '$base/cart/${parts.join(',')}';
}

String cartPermalinkFor(Cart cart, {String origin = shopOrigin}) {
  return cartPermalink(cart.lines, origin: origin);
}
