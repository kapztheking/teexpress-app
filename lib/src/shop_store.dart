import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';
import 'shopify_api.dart';

class HomeSnapshot {
  const HomeSnapshot({
    required this.collections,
    required this.newArrivals,
    required this.bestSellers,
    required this.offline,
  });

  final List<ShopCollection> collections;
  final List<Product> newArrivals;
  final List<Product> bestSellers;
  final bool offline;
}

class CollectionSnapshot {
  const CollectionSnapshot({
    required this.products,
    required this.loading,
    required this.refreshing,
    required this.offline,
    this.error,
  });

  final List<Product> products;
  final bool loading;
  final bool refreshing;
  final bool offline;
  final String? error;

  CollectionSnapshot copyWith({
    List<Product>? products,
    bool? loading,
    bool? refreshing,
    bool? offline,
    String? error,
    bool clearError = false,
  }) {
    return CollectionSnapshot(
      products: products ?? this.products,
      loading: loading ?? this.loading,
      refreshing: refreshing ?? this.refreshing,
      offline: offline ?? this.offline,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

abstract class CartStore {
  Future<Cart> read();

  Future<void> write(Cart cart);
}

class SharedPrefsCartStore implements CartStore {
  SharedPrefsCartStore(this.preferences);

  final SharedPreferences preferences;
  static const key = 'teexpress.cart.v1';

  @override
  Future<Cart> read() async {
    final raw = preferences.getString(key);
    if (raw == null || raw.isEmpty) return Cart.empty;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return Cart.empty;
      return Cart.fromJson(Map<String, dynamic>.from(decoded));
    } catch (_) {
      return Cart.empty;
    }
  }

  @override
  Future<void> write(Cart cart) async {
    await preferences.setString(key, jsonEncode(cart.toJson()));
  }
}

class ShopStore extends ChangeNotifier {
  ShopStore({required this.api, required this.cartStore});

  final ShopifyApi api;
  final CartStore cartStore;

  Cart cart = Cart.empty;
  int tabIndex = 0;
  HomeSnapshot? home;
  bool homeLoading = false;
  bool homeRefreshing = false;
  String? homeError;
  final Map<String, CollectionSnapshot> collections = {};

  void goToTab(int index) {
    if (tabIndex == index) return;
    tabIndex = index;
    notifyListeners();
  }

  Future<void> restoreCart() async {
    cart = await cartStore.read();
    notifyListeners();
  }

  Future<void> refreshHome() async {
    homeLoading = home == null;
    homeRefreshing = home != null;
    homeError = null;
    notifyListeners();
    var offline = false;
    List<ShopCollection> collectionList = home?.collections ?? const [];
    List<Product> arrivals = home?.newArrivals ?? const [];
    List<Product> sellers = home?.bestSellers ?? const [];
    var anySuccess = false;
    Object? failure;
    try {
      collectionList = collectionsForHome(await api.collections());
      offline = offline || api.lastOffline;
      anySuccess = true;
    } catch (error) {
      failure = error;
    }
    try {
      arrivals = await api.products(collectionHandle: 'new-arrivals');
      offline = offline || api.lastOffline;
      anySuccess = true;
    } catch (error) {
      failure ??= error;
    }
    try {
      sellers = await api.products(collectionHandle: 'best-sellers');
      offline = offline || api.lastOffline;
      anySuccess = true;
    } catch (error) {
      failure ??= error;
    }
    if (anySuccess) {
      home = HomeSnapshot(
        collections: collectionList,
        newArrivals: arrivals,
        bestSellers: sellers,
        offline: offline,
      );
      homeError = null;
    } else {
      homeError = failure is ShopifyException ? failure.message : 'Could not load the shop';
    }
    homeLoading = false;
    homeRefreshing = false;
    notifyListeners();
  }

  String _collectionKey(String? handle) => handle ?? '__all__';

  CollectionSnapshot? collectionState(String? handle) => collections[_collectionKey(handle)];

  Future<void> loadCollection(String? handle, {bool refresh = false}) async {
    final key = _collectionKey(handle);
    final existing = collections[key];
    collections[key] = CollectionSnapshot(
      products: existing?.products ?? const [],
      loading: existing == null || existing.products.isEmpty,
      refreshing: refresh && (existing?.products.isNotEmpty ?? false),
      offline: existing?.offline ?? false,
    );
    notifyListeners();
    try {
      final products = handle == null
          ? await api.products()
          : await api.products(collectionHandle: handle);
      collections[key] = CollectionSnapshot(
        products: products,
        loading: false,
        refreshing: false,
        offline: api.lastOffline,
      );
    } catch (error) {
      collections[key] = CollectionSnapshot(
        products: existing?.products ?? const [],
        loading: false,
        refreshing: false,
        offline: existing?.offline ?? false,
        error: error is ShopifyException ? error.message : 'Could not load this collection',
      );
    }
    notifyListeners();
  }

  Future<void> addToCart(CartLine line) => _setCart(cart.add(line));

  Future<void> setQuantity(int variantId, int quantity) => _setCart(cart.setQuantity(variantId, quantity));

  Future<void> removeFromCart(int variantId) => _setCart(cart.remove(variantId));

  Future<void> _setCart(Cart next) async {
    cart = next;
    notifyListeners();
    await cartStore.write(cart);
  }
}
