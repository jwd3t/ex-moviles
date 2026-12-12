import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'bloc/cart_bloc.dart';
import 'bloc/cart_event.dart';
import 'config/app_config.dart';
import 'views/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Solo necesario para probar SQLite en Windows/Linux/macOS desktop.
  // En Android e iOS usa sqflite nativo automáticamente.
  if (!kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  runApp(
    BlocProvider(
      create: (_) => CartBloc()..add(LoadCartEvent()),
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
