import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:easy_localization/easy_localization.dart';

import 'package:messenger/login pages/wraper.dart';
import 'package:messenger/login pages/login.dart';
import 'package:messenger/login pages/signup page.dart';
import 'package:messenger/login pages/forgot.dart';
import 'package:messenger/homepage/navigation.dart';

import 'package:messenger/widgets/theme_controller.dart';
import 'package:messenger/widgets/themes.dart';

import 'login pages/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await EasyLocalization.ensureInitialized();
  await GetStorage.init();
  Get.put(ThemeController());

  runApp(
    EasyLocalization(
      supportedLocales: [Locale('en'), Locale('hi'), Locale('fr')],
      path: 'assets/translations',
      fallbackLocale: Locale('en'),
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeController = Get.find<ThemeController>();

    return Obx(() => GetMaterialApp(
      key: ValueKey(context.locale.languageCode),
      debugShowCheckedModeBanner: false,
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: themeController.themeMode.value,
      locale: context.locale,
      supportedLocales: context.supportedLocales,
      localizationsDelegates: context.localizationDelegates,
      initialRoute: '/splash',
      getPages: [
        GetPage(name: '/splash', page: () => const SplashScreen()),
        GetPage(name: '/', page: () => const Wrapper()),
        GetPage(name: '/login', page: () => const MyLogin()),
        GetPage(name: '/signup', page: () => const SignUp()),
        GetPage(name: '/forgot', page: () => const Forgot()),
        GetPage(name: '/home', page: () => const MainNavigation()),
      ],
    ));
  }
}
