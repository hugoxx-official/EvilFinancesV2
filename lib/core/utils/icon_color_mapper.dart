import 'package:flutter/material.dart';

class IconMapper {
  static IconData getIcon(String? iconName) {
    if (iconName == null) return Icons.category_rounded;

    switch (iconName) {
      case 'restaurant':
        return Icons.restaurant_rounded;
      case 'directions_car':
        return Icons.directions_car_rounded;
      case 'home':
        return Icons.home_rounded;
      case 'electrical_services':
        return Icons.electrical_services_rounded;
      case 'favorite':
        return Icons.favorite_rounded;
      case 'sports_esports':
        return Icons.sports_esports_rounded;
      case 'shopping_bag':
        return Icons.shopping_bag_rounded;
      case 'school':
        return Icons.school_rounded;
      case 'subscriptions':
        return Icons.subscriptions_rounded;
      case 'work':
        return Icons.work_rounded;
      case 'laptop':
        return Icons.laptop_rounded;
      case 'trending_up':
        return Icons.trending_up_rounded;
      case 'payments':
        return Icons.payments_rounded;
      case 'savings':
        return Icons.savings_rounded;
      case 'more_horiz':
        return Icons.more_horiz_rounded;
      case 'account_balance':
        return Icons.account_balance_rounded;
      case 'account_balance_wallet':
        return Icons.account_balance_wallet_rounded;
      case 'credit_card':
        return Icons.credit_card_rounded;
      case 'shield':
        return Icons.shield_rounded;
      case 'flight':
        return Icons.flight_rounded;
      case 'beach_access':
        return Icons.beach_access_rounded;
      case 'directions_bike':
        return Icons.directions_bike_rounded;
      case 'car_repair':
        return Icons.car_repair_rounded;
      case 'medical_services':
        return Icons.medical_services_rounded;
      default:
        return Icons.category_rounded;
    }
  }

  static String getIconName(IconData icon) {
    if (icon == Icons.restaurant_rounded) return 'restaurant';
    if (icon == Icons.directions_car_rounded) return 'directions_car';
    if (icon == Icons.home_rounded) return 'home';
    if (icon == Icons.electrical_services_rounded) return 'electrical_services';
    if (icon == Icons.favorite_rounded) return 'favorite';
    if (icon == Icons.sports_esports_rounded) return 'sports_esports';
    if (icon == Icons.shopping_bag_rounded) return 'shopping_bag';
    if (icon == Icons.school_rounded) return 'school';
    if (icon == Icons.subscriptions_rounded) return 'subscriptions';
    if (icon == Icons.work_rounded) return 'work';
    if (icon == Icons.laptop_rounded) return 'laptop';
    if (icon == Icons.trending_up_rounded) return 'trending_up';
    if (icon == Icons.payments_rounded) return 'payments';
    if (icon == Icons.savings_rounded) return 'savings';
    return 'more_horiz';
  }
}

class ColorMapper {
  static Color getColor(String? hexString, {Color fallback = Colors.grey}) {
    if (hexString == null || hexString.isEmpty) return fallback;
    try {
      final hexCode = hexString.replaceAll('#', '');
      return Color(int.parse('FF$hexCode', radix: 16));
    } catch (_) {
      return fallback;
    }
  }

  static String toHex(Color color) {
    return '#${color.value.toRadixString(16).substring(2).toUpperCase()}';
  }
}
