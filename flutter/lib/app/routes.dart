import 'package:flutter/material.dart';
import '../features/home/screens/home_screen.dart';
import '../features/food/screens/shop_list_screen.dart';
import '../features/auth/screens/login_screen.dart';
import '../features/home/screens/location_screen.dart';
import '../features/profile/screens/account_screen.dart';

class Routes {
  static const home = '/';

  static final Map<String, WidgetBuilder> all = {
    home: (_) => const HomeScreen(),
    '/shops': (_) => const ShopListScreen(),
    '/location': (_) => const LocationScreen(),
    '/login': (_) => const LoginScreen(),
    '/account': (_) => const AccountScreen(),
  };
}
