import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'config/app_config.dart';
import 'providers/cart_provider.dart';
import 'views/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Con Drift no hace falta sqfliteFfiInit: funciona en Android, iOS y Windows.
  final cartProvider = CartProvider();
  await cartProvider.loadCart();

  runApp(
    ChangeNotifierProvider.value(
      value: cartProvider,
      child: const NetStoreApp(),
    ),
  );
}

class NetStoreApp extends StatelessWidget {
  const NetStoreApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: AppConfig.seedColor),
      ),
      home: const HomeScreen(),
    );
  }
}
