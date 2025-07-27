import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';

class Language extends StatefulWidget {
  const Language({super.key});

  @override
  State<Language> createState() => _LanguageState();
}

class _LanguageState extends State<Language> {
  final List<Locale> _supportedLocales = const [
    Locale('en'),
    Locale('hi'),
    Locale('fr'),
  ];

  @override
  Widget build(BuildContext context) {
   // print("🌐 Locale changed to: ${context.locale}");

    Locale currentLocale = context.locale;

    return Scaffold(
      appBar: AppBar(
        title: Text('language'.tr()),
        centerTitle: true,
      ),
      body: ListView.builder(
        itemCount: _supportedLocales.length,
        itemBuilder: (context, index) {
          final locale = _supportedLocales[index];
          final isSelected = locale == currentLocale;

          return ListTile(
            leading: Icon(
              isSelected ? Icons.check_circle : Icons.circle_outlined,
              color: isSelected ? Colors.green : Colors.grey,
            ),
            title: Text(_languageName(locale.languageCode)),
            onTap: () async {
              await context.setLocale(locale);
              Navigator.pop(context); // Refresh selection
            },
          );
        },
      ),
    );
  }

  String _languageName(String code) {
    switch (code) {
      case 'en':
        return 'English';
      case 'hi':
        return 'हिंदी';
      case 'fr':
        return 'Français';
      default:
        return code.toUpperCase();
    }
  }
}
