import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'features/auth/viewmodel/auth_viewmodel.dart';
import 'features/battle/viewmodel/battle_viewmodel.dart';
import 'features/home/viewmodel/home_viewmodel.dart';
import 'features/inbox/viewmodel/inbox_viewmodel.dart';
import 'features/profile/viewmodel/profile_viewmodel.dart';
import 'features/auth/completeyourprofile/viewmodel/profile_setup_viewmodel.dart';
import 'features/management/viewmodel/academy_provider.dart';
import 'features/strategy/viewmodel/strategy_viewmodel.dart';
import 'app/app.dart';
import 'app/theme_controller.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final themeController = ThemeController();
  await themeController.load();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: themeController),
        ChangeNotifierProvider(create: (_) => AuthViewmodel()),
        ChangeNotifierProvider(create: (_) => BattleViewmodel()),
        ChangeNotifierProvider(create: (_) => ProfileViewmodel()),
        ChangeNotifierProvider(create: (_) => ProfileSetupViewmodel()),
        ChangeNotifierProvider(create: (_) => AcademyProvider()),
        ChangeNotifierProvider(create: (_) => StrategyViewmodel()),
        ChangeNotifierProvider(create: (_) => InboxViewModel()),
      ],
      child: const MyApp(),
    ),
  );
}
