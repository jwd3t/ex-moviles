import 'package:flutter/material.dart';

/// Centraliza los valores y los INTERRUPTORES (feature flags) del proyecto.
/// [MODIFICAR] Si en el examen NO piden un extra, solo ponlo en `false`.
class AppConfig {
  // [MODIFICAR] Nombre visible en el AppBar y título de la app
  static const String appName = 'NetStore';

  // [MODIFICAR] Endpoints del API REST
  static const String baseUrl = 'https://fakestoreapi.com';
  static const String productsEndpoint = '$baseUrl/products';
  static const String loginEndpoint = '$baseUrl/auth/login';

  // [INTERRUPTORES] Cambia true <-> false según lo que pida tu examen
  static const bool enableLogin = false;          // true = inicia en LoginScreen
  static const bool enableSearch = true;          // true = barra de búsqueda en Productos
  static const bool enableCategoryFilter = true;  // true = chips de categoría en Productos
  static const bool enableFavorites = true;       // true = pestaña y corazones de Favoritos

  // [MODIFICAR] Nombres de archivo SQLite y tabla local del carrito
  static const String dbName = 'netstore.db';
  static const int dbVersion = 1;
  static const String cartTable = 'cart_items';

  // [MODIFICAR] Símbolo de moneda y color semilla Material 3
  static const String currencySymbol = '\$';
  static const Color seedColor = Color(0xFF01284B);
}
