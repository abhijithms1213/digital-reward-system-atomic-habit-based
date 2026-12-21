import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'screens/tracker/page.dart';
import 'screens/info/page.dart';
import 'screens/lottie/bindings.dart';
import 'screens/lottie/page.dart';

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
      // routes
      getPages: [
        GetPage(name: '/', page: () => LottiePage(), binding: LottieBindings()),
        GetPage(name: '/tracker', page: () => const TrackerPage()),
        GetPage(name: '/about', page: () => const ScreenAbout()),
      ],
    );
  }
}
