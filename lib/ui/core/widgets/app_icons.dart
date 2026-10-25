import 'package:flutter/material.dart';

/// Converte o nome de um Material Symbol (como vem do protótipo e do
/// Firestore, ex.: "storefront") no ícone do Flutter.
IconData appIcon(String? name) => _icons[name] ?? Icons.storefront_outlined;

const _icons = <String, IconData>{
  'air': Icons.air,
  'apparel': Icons.checkroom,
  'bolt': Icons.bolt,
  'build': Icons.build_outlined,
  'checkroom': Icons.checkroom,
  'chair': Icons.chair_outlined,
  'construction': Icons.construction,
  'devices': Icons.devices_outlined,
  'directions_car': Icons.directions_car_outlined,
  'fitness_center': Icons.fitness_center,
  'footprint': Icons.directions_walk,
  'home': Icons.home_outlined,
  'home_repair_service': Icons.home_repair_service_outlined,
  'inventory_2': Icons.inventory_2_outlined,
  'layers': Icons.layers_outlined,
  'local_shipping': Icons.local_shipping_outlined,
  'moped': Icons.moped_outlined,
  'phonelink_ring': Icons.phonelink_ring_outlined,
  'restaurant': Icons.restaurant,
  'shopping_bag': Icons.shopping_bag_outlined,
  'spa': Icons.spa_outlined,
  'sports_esports': Icons.sports_esports_outlined,
  'sports_soccer': Icons.sports_soccer,
  'store': Icons.store_outlined,
  'storefront': Icons.storefront_outlined,
  'verified': Icons.verified_outlined,
};
