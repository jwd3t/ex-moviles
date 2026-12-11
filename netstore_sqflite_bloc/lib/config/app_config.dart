import 'package:flutter/material.dart';

/// Centraliza los valores que más suelen cambiar entre exámenes.
/// [MODIFICAR] Si en el examen te dan otra API, nombre de app o tabla, empieza aquí.
class AppConfig {
  // [MODIFICAR] Nombre visible en el AppBar y título de la app
  static const String appName = 'NetStore (sqflite + BLoC)';

  // [MODIFICAR] Endpoint principal del API REST
  static const String baseUrl = 'https://fakestoreapi.com';
  static const String productsEndpoint = '$baseUrl/products';

  // [MODIFICAR] Nombre del archivo SQLite y tabla local
  static const String dbName = 'netstore.db';
  // Sube a 2, 3... si cambias columnas en cart_database.dart después de haber corrido la app
  static const int dbVersion = 1;
  static const String cartTable = 'cart_items';

  // [MODIFICAR] Símbolo de moneda y color semilla Material 3
  static const String currencySymbol = '\$';
  static const Color seedColor = Color(0xFF01284B);
}
