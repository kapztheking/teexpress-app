import 'package:flutter_test/flutter_test.dart';
import 'package:teexpress/src/models.dart';

const feed = '''
{
  "products": [
    {
      "id": 100,
      "title": "Core Combed Tee",
      "handle": "core-combed-tee",
      "vendor": "Casual Classics",
      "product_type": "T-Shirts",
      "tags": ["Mens", "customizable"],
      "body_html": "<p>Soft <strong>cotton</strong> tee.</p><ul><li>Crew neck</li></ul>",
      "created_at": "2026-01-02T00:00:00Z",
      "published_at": "2026-02-01T00:00:00Z",
      "options": [
        {"name": "Color", "position": 1, "values": ["Black", "White"]},
        {"name": "Size", "position": 2, "values": ["S", "M"]}
      ],
      "images": [
        {"id": 1, "src": "https://cdn.shopify.com/s/files/tee.jpg", "variant_ids": [11, 12]},
        {"id": 2, "src": "//cdn.shopify.com/s/files/tee-white.jpg", "variant_ids": [21, 22]}
      ],
      "variants": [
        {"id": 11, "title": "Black / S", "option1": "Black", "option2": "S", "option3": null, "price": "12.99", "compare_at_price": "15.00", "available": true, "sku": "TEE-BLK-S", "featured_image": {"src": "https://cdn.shopify.com/s/files/tee.jpg"}},
        {"id": 12, "title": "Black / M", "option1": "Black", "option2": "M", "option3": null, "price": "12.99", "compare_at_price": null, "available": false, "sku": "TEE-BLK-M"},
        {"id": 21, "title": "White / S", "option1": "White", "option2": "S", "option3": null, "price": "13.50", "available": true, "sku": "TEE-WHT-S"},
        {"id": 22, "title": "White / M", "option1": "White", "option2": "M", "option3": null, "price": "13.50", "available": true, "sku": "TEE-WHT-M"}
      ]
    },
    {
      "id": 200,
      "title": "Plain Cap",
      "handle": "plain-cap",
      "vendor": "Atlantis",
      "product_type": "Caps",
      "tags": "Accessories, customizable",
      "body_html": "",
      "published_at": "2026-03-01T00:00:00Z",
      "options": [{"name": "Title", "position": 1, "values": ["Default Title"]}],
      "images": [],
      "variants": [
        {"id": 30, "title": "Default Title", "option1": "Default Title", "price": "5.50", "available": false, "sku": "CAP"}
      ]
    },
    {"title": "Missing id"}
  ]
}
''';

void main() {
  group('product parsing', () {
    late List<Product> products;
    late Product tee;

    setUp(() {
      products = parseProductsDocument(feed);
      tee = products.first;
    });

    test('reads the live products.json shape and skips invalid rows', () {
      expect(products, hasLength(2));
      expect(tee.id, 100);
      expect(tee.title, 'Core Combed Tee');
      expect(tee.handle, 'core-combed-tee');
      expect(tee.vendor, 'Casual Classics');
      expect(tee.productType, 'T-Shirts');
      expect(tee.tags, ['Mens', 'customizable']);
      expect(tee.bodyHtml, contains('<strong>cotton</strong>'));
      expect(tee.publishedAt, DateTime.utc(2026, 2, 1));
      expect(products[1].tags, ['Accessories', 'customizable']);
    });

    test('parses colour and size variants, prices and availability', () {
      expect(tee.colorOption?.values, ['Black', 'White']);
      expect(tee.sizeOption?.values, ['S', 'M']);
      expect(tee.variants, hasLength(4));
      final blackMedium = tee.variantMatching('Black', 'M');
      expect(blackMedium?.id, 12);
      expect(blackMedium?.available, isFalse);
      expect(blackMedium?.sku, 'TEE-BLK-M');
      final blackSmall = tee.variantMatching('Black', 'S');
      expect(blackSmall?.available, isTrue);
      expect(blackSmall?.price, 12.99);
      expect(blackSmall?.compareAtPrice, 15);
      expect(blackSmall?.onSale, isTrue);
      expect(tee.isValueAvailable(tee.sizeOption!, 'M', other: 'Black'), isFalse);
      expect(tee.isValueAvailable(tee.sizeOption!, 'M', other: 'White'), isTrue);
      expect(tee.isValueAvailable(tee.colorOption!, 'Black'), isTrue);
      expect(tee.inStock, isTrue);
      expect(tee.priceLabelFor(null), 'From £12.99');
      expect(tee.priceLabelFor(tee.variantMatching('White', 'S')), '£13.50');
      expect(formatGbp(11), '£11.00');
    });

    test('normalises image urls and picks the colour image', () {
      expect(tee.images[1].src, 'https://cdn.shopify.com/s/files/tee-white.jpg');
      expect(tee.imageUrlFor(tee.variantMatching('White', 'S')), 'https://cdn.shopify.com/s/files/tee-white.jpg');
      expect(tee.imageUrlFor(tee.variantMatching('Black', 'S')), 'https://cdn.shopify.com/s/files/tee.jpg');
      expect(
        sizedImage('https://cdn.shopify.com/s/files/tee.jpg?v=1', 600),
        'https://cdn.shopify.com/s/files/tee.jpg?v=1&width=600',
      );
    });

    test('a single default variant has no colour or size pickers', () {
      final cap = products[1];
      expect(cap.isSimple, isTrue);
      expect(cap.primaryOption, isNull);
      expect(cap.secondaryOption, isNull);
      expect(cap.inStock, isFalse);
      expect(cap.variantMatching(null, null)?.id, 30);
    });

    test('search, stock filter and sort use the parsed products', () {
      final filter = ProductFilter(query: 'combed tee', inStockOnly: true);
      expect(filter.apply(products).map((product) => product.id), [100]);
      expect(const ProductFilter(productType: 'Caps').apply(products).single.title, 'Plain Cap');
      final byPrice = const ProductFilter(sort: ProductSort.priceLow).apply(products);
      expect(byPrice.first.id, 200);
      final newest = const ProductFilter(sort: ProductSort.newest).apply(products);
      expect(newest.first.id, 200);
    });

    test('rejects a feed that is not an object', () {
      expect(() => parseProductsDocument('[]'), throwsFormatException);
    });
  });

  group('collections', () {
    test('orders real garment collections ahead of the rest', () {
      const raw = '''
      {"collections":[
        {"id": 1, "title": "Joggers", "handle": "joggers", "products_count": 2, "image": null},
        {"id": 2, "title": "Hoodies", "handle": "hoodies", "products_count": 12, "image": {"src": "//cdn.shopify.com/hoodies.jpg"}},
        {"id": 3, "title": "Empty", "handle": "empty", "products_count": 0},
        {"id": 4, "title": "Customised T-Shirts", "handle": "t-shirts", "products_count": 31},
        {"handle": "missing-id", "title": "Nope"}
      ]}
      ''';
      final collections = collectionsForHome(parseCollectionsDocument(raw));
      expect(collections.map((collection) => collection.handle), ['t-shirts', 'hoodies', 'joggers']);
      expect(collections[1].imageUrl, 'https://cdn.shopify.com/hoodies.jpg');
    });
  });
}
