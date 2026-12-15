import 'dart:convert';

import 'package:http/http.dart' as http;

import 'json_cache.dart';
import 'json_cache_open_stub.dart' if (dart.library.io) 'json_cache_open_io.dart' as cache_open;
import 'models.dart';

const defaultShopBase = String.fromEnvironment(
  'SHOP_BASE',
  defaultValue: 'https://www.teexpress.co.uk',
);

class ShopifyException implements Exception {
  ShopifyException(this.message);

  final String message;

  @override
  String toString() => message;
}

class ShopifyApi {
  ShopifyApi({http.Client? client, this.cache, this.base = defaultShopBase}) : _client = client ?? http.Client();

  final http.Client _client;
  final JsonCache? cache;
  final String base;

  bool lastOffline = false;

  static Future<JsonCache> openCache() async {
    try {
      return await cache_open.openJsonCache();
    } catch (_) {
      return MemoryJsonCache();
    }
  }

  Future<List<ShopCollection>> collections() async {
    final key = 'collections';
    try {
      final body = await _get('/collections.json');
      final parsed = parseCollectionsDocument(body);
      await cache?.write(key, body);
      lastOffline = false;
      return parsed;
    } catch (error) {
      final cached = await cache?.read(key);
      if (cached != null) {
        lastOffline = true;
        return parseCollectionsDocument(cached);
      }
      throw ShopifyException(_message(error));
    }
  }

  Future<List<Product>> products({String? collectionHandle}) async {
    final key = collectionHandle == null ? 'products' : 'collection:$collectionHandle';
    try {
      final maps = await _productPages(collectionHandle);
      await cache?.write(key, jsonEncode(maps));
      lastOffline = false;
      return _productsFromMaps(maps);
    } catch (error) {
      final cached = await cache?.read(key);
      if (cached != null) {
        lastOffline = true;
        final decoded = jsonDecode(cached);
        if (decoded is List) {
          return _productsFromMaps(decoded);
        }
      }
      throw ShopifyException(_message(error));
    }
  }

  List<Product> _productsFromMaps(List<dynamic> maps) {
    final products = <Product>[];
    for (final item in maps) {
      if (item is! Map) continue;
      final product = parseProductMap(Map<String, dynamic>.from(item));
      if (product != null) products.add(product);
    }
    return products;
  }

  Future<List<Map<String, dynamic>>> _productPages(String? collectionHandle) async {
    final path = collectionHandle == null
        ? '/products.json'
        : '/collections/${Uri.encodeComponent(collectionHandle)}/products.json';
    final maps = <Map<String, dynamic>>[];
    for (var page = 1; page <= 20; page++) {
      final body = await _get(path, {'limit': '250', 'page': '$page'});
      final decoded = jsonDecode(body);
      if (decoded is! Map || decoded['products'] is! List) {
        throw ShopifyException('Product feed was not recognised');
      }
      final batch = decoded['products'] as List;
      for (final item in batch) {
        if (item is Map) maps.add(Map<String, dynamic>.from(item));
      }
      if (batch.length < 250) break;
    }
    return maps;
  }

  Future<String> _get(String path, [Map<String, String>? query]) async {
    final root = base.endsWith('/') ? base.substring(0, base.length - 1) : base;
    final uri = Uri.parse('$root$path').replace(queryParameters: query);
    final response = await _client
        .get(uri, headers: const {'Accept': 'application/json', 'User-Agent': 'TeeXpress/1.0'})
        .timeout(const Duration(seconds: 25));
    if (response.statusCode != 200) {
      throw ShopifyException('Shop returned ${response.statusCode}');
    }
    return response.body;
  }

  String _message(Object error) {
    if (error is ShopifyException) return error.message;
    return 'Could not reach Tee Xpress';
  }
}
