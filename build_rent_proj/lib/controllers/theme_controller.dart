import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeController extends GetxController {
  static ThemeController get instance => Get.find<ThemeController>();

  ThemeMode mode = ThemeMode.light;

  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();

    if (prefs.getBool('build_rent_dark_theme') == true) {
      mode = ThemeMode.dark;
    } else {
      mode = ThemeMode.light;
    }
  }

  Future<void> toggle() async {
    if (mode == ThemeMode.dark) {
      mode = ThemeMode.light;
    } else {
      mode = ThemeMode.dark;
    }

    Get.changeThemeMode(mode);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(
      'build_rent_dark_theme',
      mode == ThemeMode.dark,
    );
  }
}