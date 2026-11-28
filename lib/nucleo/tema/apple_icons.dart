// ignore_for_file: constant_identifier_names
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Iconos estilo **SF Symbols** (Apple) vía `CupertinoIcons`.
///
/// Mapea los `Icons.*` de Material que usaba la app a su equivalente Apple,
/// conservando los nombres originales (snake_case) para que el cambio sea sólo
/// visual. Donde SF Symbols no tiene equivalente en `CupertinoIcons`
/// (`restaurant`, `soup_kitchen`, `local_cafe`, `local_bar`, `dinner_dining`)
/// se conserva el `Icons.*` original.
abstract final class AppleIcons {
  // --- Navegación / pestañas ---
  static const IconData dashboard_outlined = CupertinoIcons.square_grid_2x2;
  static const IconData dashboard_rounded = CupertinoIcons.square_grid_2x2;
  static const IconData point_of_sale_outlined = CupertinoIcons.creditcard;
  static const IconData point_of_sale_rounded = CupertinoIcons.creditcard;
  static const IconData soup_kitchen_outlined = Icons.soup_kitchen_outlined;
  static const IconData soup_kitchen_rounded = Icons.soup_kitchen_rounded;

  // --- Marca / categorías gastronómicas (sin SF Symbol directo) ---
  static const IconData restaurant_rounded = Icons.restaurant_rounded;
  static const IconData restaurant_menu_rounded = CupertinoIcons.list_bullet;
  static const IconData dinner_dining_rounded = Icons.dinner_dining_rounded;
  static const IconData local_cafe_rounded = Icons.local_cafe_rounded;
  static const IconData local_bar_rounded = Icons.local_bar_rounded;

  // --- Acciones ---
  static const IconData add_rounded = CupertinoIcons.add;
  static const IconData add_circle_outline_rounded = CupertinoIcons.add_circled;
  static const IconData remove_rounded = CupertinoIcons.minus;
  static const IconData remove_circle_outline_rounded = CupertinoIcons.minus_circle;
  static const IconData arrow_forward = CupertinoIcons.forward;
  static const IconData arrow_forward_rounded = CupertinoIcons.forward;
  static const IconData send_rounded = CupertinoIcons.paperplane;
  static const IconData play_arrow_rounded = CupertinoIcons.play_arrow;
  static const IconData restart_alt_rounded = CupertinoIcons.arrow_clockwise;
  static const IconData edit_outlined = CupertinoIcons.square_pencil;
  static const IconData circle = CupertinoIcons.circle;

  // --- Estado / verificación ---
  static const IconData check_circle_outline = CupertinoIcons.checkmark_circle;
  static const IconData check_circle_outline_rounded = CupertinoIcons.checkmark_circle;
  static const IconData task_alt_rounded = CupertinoIcons.checkmark_alt_circle;
  static const IconData verified_outlined = CupertinoIcons.checkmark_seal;
  static const IconData rule_rounded = CupertinoIcons.checkmark_seal;
  static const IconData star_rounded = CupertinoIcons.star;
  static const IconData warning_rounded = CupertinoIcons.exclamationmark_triangle;
  static const IconData warning_amber_rounded = CupertinoIcons.exclamationmark_triangle;
  static const IconData fact_check_outlined = CupertinoIcons.doc_checkmark;

  // --- IA / análisis ---
  static const IconData auto_awesome = CupertinoIcons.sparkles;
  static const IconData auto_awesome_rounded = CupertinoIcons.wand_stars;
  static const IconData psychology_alt_rounded = CupertinoIcons.lightbulb;
  static const IconData query_stats_rounded = CupertinoIcons.chart_bar;
  static const IconData trending_up_rounded = CupertinoIcons.arrow_up_right;
  static const IconData trending_down_rounded = CupertinoIcons.arrow_down_right;

  // --- Apariencia (modo claro/oscuro) ---
  static const IconData sun_max = CupertinoIcons.sun_max;
  static const IconData sun_min = CupertinoIcons.sun_min;
  static const IconData moon = CupertinoIcons.moon;
  static const IconData moon_stars = CupertinoIcons.moon_stars;

  // --- Comercio / inventario ---
  static const IconData payments_outlined = CupertinoIcons.money_dollar_circle;
  static const IconData receipt_long_outlined = CupertinoIcons.doc_text;
  static const IconData shopping_bag_outlined = CupertinoIcons.bag;
  static const IconData inventory_2_outlined = CupertinoIcons.cube_box;
}
