import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:messenger/widgets/theme_controller.dart';

class ThemeApp extends StatefulWidget {
  ThemeApp({super.key});

  @override
  State<ThemeApp> createState() => _ThemeAppState();
}

class _ThemeAppState extends State<ThemeApp> {
  final ThemeController themeController = Get.find();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Theme Settings'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Obx(() => Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Dark Mode',
              style: TextStyle(fontSize: 18),
            ),
            Switch(
              value: themeController.themeMode.value == ThemeMode.dark,
              onChanged: (value) {
                themeController.toggleTheme(value);
              },
            ),
          ],
        )),
      ),
    );
  }
}
