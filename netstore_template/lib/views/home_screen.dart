import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_config.dart';
import '../providers/cart_provider.dart';
import 'cart_screen.dart';
import 'products_screen.dart';

/// Pantalla principal con 2 pestañas: Productos y Carrito.
/// [MODIFICAR] Si el examen pide TabBar arriba en vez de NavigationBar abajo,
/// cambia `Scaffold` por `DefaultTabController(length: 2, child: Scaffold(appBar: AppBar(bottom: TabBar(...)), body: TabBarView(...)))`.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  // [MODIFICAR] Si agregas una 3ra pestaña (ej. Favoritos o Perfil), añádela aquí y en `destinations`
  final List<Widget> _screens = const [
    ProductsScreen(),
    CartScreen(),
  ];

  final List<String> _titles = const [
    AppConfig.appName,
    'Carrito de Compras',
  ];

  @override
  Widget build(BuildContext context) {
    final cartCount = context.watch<CartProvider>().totalItemsCount;

    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_currentIndex]),
      ),
      body: _screens[_currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) => setState(() => _currentIndex = index),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.storefront_outlined),
            selectedIcon: Icon(Icons.storefront),
            label: 'Productos',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: cartCount > 0,
              label: Text('$cartCount'),
              child: const Icon(Icons.shopping_cart_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: cartCount > 0,
              label: Text('$cartCount'),
              child: const Icon(Icons.shopping_cart),
            ),
            label: 'Carrito',
          ),
        ],
      ),
    );
  }
}
