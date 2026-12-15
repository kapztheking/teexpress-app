import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'src/scope.dart';
import 'src/shell.dart';
import 'src/shop_store.dart';
import 'src/shopify_api.dart';
import 'src/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.dark);
  final cache = await ShopifyApi.openCache();
  final preferences = await SharedPreferences.getInstance();
  final store = ShopStore(
    api: ShopifyApi(cache: cache),
    cartStore: SharedPrefsCartStore(preferences),
  );
  await store.restoreCart();
  runApp(TeeApp(store: store));
  unawaited(store.refreshHome());
}

class TeeApp extends StatelessWidget {
  const TeeApp({required this.store, super.key});

  final ShopStore store;

  @override
  Widget build(BuildContext context) {
    return ShopScope(
      store: store,
      child: MaterialApp(
        title: 'Tee Xpress',
        debugShowCheckedModeBanner: false,
        scrollBehavior: const AppScrollBehavior(),
        theme: buildTheme(),
        home: const ShopShell(),
      ),
    );
  }
}
