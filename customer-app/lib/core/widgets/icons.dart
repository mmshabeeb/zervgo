import 'package:flutter/material.dart';

/// Maps the category icon names from `contracts/categories.json` (lucide
/// names, shared with the Admin panel) to outlined Material icons.
IconData categoryIcon(String name) => switch (name) {
      'zap' => Icons.bolt_outlined,
      'wrench' => Icons.plumbing_outlined,
      'snowflake' => Icons.ac_unit_outlined,
      'hammer' => Icons.handyman_outlined,
      'car' => Icons.directions_car_outlined,
      'utensils' => Icons.restaurant_outlined,
      'sparkles' => Icons.cleaning_services_outlined,
      'paintbrush' => Icons.format_paint_outlined,
      'cog' => Icons.settings_outlined,
      'sprout' => Icons.yard_outlined,
      'shield' => Icons.shield_outlined,
      'baby' => Icons.child_care_outlined,
      'heart' => Icons.volunteer_activism_outlined,
      'shirt' => Icons.dry_cleaning_outlined,
      'bug' => Icons.pest_control_outlined,
      'brick-wall' => Icons.foundation_outlined,
      'flame' => Icons.local_fire_department_outlined,
      'scissors' => Icons.content_cut,
      'waves' => Icons.spa_outlined,
      'package' => Icons.inventory_2_outlined,
      'refrigerator' => Icons.kitchen_outlined,
      'cctv' => Icons.videocam_outlined,
      'droplet' => Icons.water_drop_outlined,
      'book-open' => Icons.menu_book_outlined,
      'camera' => Icons.photo_camera_outlined,
      'flag' => Icons.flag_outlined,
      'truck' => Icons.local_shipping_outlined,
      _ => Icons.home_repair_service_outlined,
    };
