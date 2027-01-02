import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:drewardsystem/screens/home/view/home_page.dart';
import 'screens/about/view/about_page.dart';
import 'screens/lottie/bindings.dart';
import 'screens/lottie/view/lottie_page.dart';
import 'package:drewardsystem/screens/settings/view/settings_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Digital Reward System',
      initialRoute: '/',
      theme: ThemeData(
        brightness: Brightness.light,
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xff00b96b),
          brightness: Brightness.light,
        ),
      ),
      themeMode: ThemeMode.light,
      // routes
      getPages: [
        GetPage(name: '/', page: () => const TrackerPage()),
        GetPage(
          name: '/reward',
          page: () => const LottiePage(),
          binding: LottieBindings(),
        ),
        GetPage(name: '/tracker', page: () => const TrackerPage()),
        GetPage(name: '/about', page: () => const ScreenAbout()),
        GetPage(name: '/settings', page: () => const SettingsPage()),
      ],
    );
  }
}
