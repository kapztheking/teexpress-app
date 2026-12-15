import 'package:material_ui/material_ui.dart';

import 'about_screen.dart';
import 'cart_screen.dart';
import 'home_screen.dart';
import 'scope.dart';
import 'theme.dart';

class ShopShell extends StatelessWidget {
  const ShopShell({super.key});

  @override
  Widget build(BuildContext context) {
    final store = ShopScope.of(context);
    final count = store.cart.count;
    final index = store.tabIndex;
    return Scaffold(
      body: IndexedStack(
        index: index,
        children: const [HomeScreen(), CartScreen(), AboutScreen()],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        backgroundColor: Brand.card,
        indicatorColor: const Color(0xFFFFE4E6),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: 'Outfit',
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? Brand.ink : Brand.muted,
          );
        }),
        onDestinationSelected: store.goToTab,
        destinations: [
          const NavigationDestination(icon: Icon(Icons.storefront_outlined), selectedIcon: Icon(Icons.storefront), label: 'Shop'),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: count > 0,
              backgroundColor: Brand.red,
              label: Text(count > 99 ? '99+' : '$count'),
              child: const Icon(Icons.shopping_bag_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: count > 0,
              backgroundColor: Brand.red,
              label: Text(count > 99 ? '99+' : '$count'),
              child: const Icon(Icons.shopping_bag),
            ),
            label: 'Cart',
          ),
          const NavigationDestination(icon: Icon(Icons.info_outline), selectedIcon: Icon(Icons.info), label: 'About'),
        ],
      ),
    );
  }
}
