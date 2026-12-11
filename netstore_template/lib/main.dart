import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'config/app_config.dart';
import 'providers/cart_provider.dart';
import 'views/home_screen.dart';

void main() async {
  // Necesario antes de inicializar SQLite u otros plugins en `main()`
  WidgetsFlutterBinding.ensureInitialized();

  // Permite que SQLite (`sqflite`) también funcione en Windows/Linux/macOS al probar en PC.
  // En Android e iOS sigue usando `sqflite` nativo automáticamente.
  if (!kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  // Cargamos el carrito guardado desde SQLite antes de renderizar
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
