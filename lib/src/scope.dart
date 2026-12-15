import 'package:material_ui/material_ui.dart';

import 'shop_store.dart';

class ShopScope extends InheritedNotifier<ShopStore> {
  const ShopScope({required ShopStore store, required super.child, super.key}) : super(notifier: store);

  static ShopStore of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<ShopScope>();
    assert(scope != null, 'ShopScope is missing');
    return scope!.notifier!;
  }
}
