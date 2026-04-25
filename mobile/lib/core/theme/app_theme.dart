import 'package:flutter/material.dart';

import '../../design_system/tokens/colors.dart';

class AppTheme {
  AppTheme._();

  static ThemeData light() {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: AppColors.appBg,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.brandOrange,
        primary: AppColors.brandOrange,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.brandOrange,
        foregroundColor: Colors.white,
      ),
    );
  }
}
