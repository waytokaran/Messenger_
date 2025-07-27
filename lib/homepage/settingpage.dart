import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:easy_localization/easy_localization.dart';

// Navigation targets
import 'package:messenger/widgets/settings_widgets.dart';
import 'package:messenger/homepage/setting_nav/about.dart';
import 'package:messenger/homepage/setting_nav/theme_app.dart';
import 'package:messenger/homepage/setting_nav/notification_settings.dart';
import 'package:messenger/homepage/setting_nav/language.dart';
import 'package:messenger/homepage/setting_nav/invite_friend.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final currentUser = FirebaseAuth.instance.currentUser!;
  Map<String, dynamic>? userData;

  @override
  void initState() {
    super.initState();
    fetchUserData();
  }

  Future<void> fetchUserData() async {
    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(currentUser.uid)
        .get();

    if (doc.exists) {
      setState(() {
        userData = doc.data();
      });
    }
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('confirm_logout')),
        content: Text(tr('logout_warning')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('cancel')),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr('logout')),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await FirebaseAuth.instance.signOut();
      Get.offAllNamed('/');
    }
  }

  @override
  Widget build(BuildContext context) {
    final displayName = userData?['displayName'] ?? 'No Name';
    final photoURL = userData?['photoURL'];
    final textColor = Theme.of(context).textTheme.bodyLarge?.color;

    return Scaffold(
      body: ListView(
        children: [
          const SizedBox(height: 30),
          Center(
            child: CircleAvatar(
              radius: 60,
              backgroundImage: (photoURL != null && photoURL.isNotEmpty)
                  ? NetworkImage(photoURL)
                  : null,
              child: (photoURL == null || photoURL.isEmpty)
                  ? Text(
                displayName[0],
                style: TextStyle(fontSize: 45, color: textColor),
              )
                  : null,
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: Text(
              displayName,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),
          ),
          const SizedBox(height: 40),

          SettingsTile(
            icon: Icons.person_outline,
            title: tr("profile"),
            subtitle: tr("profile_info"),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => AboutPage(
                    name: displayName,
                    email: currentUser.email ?? 'Not set',
                    passwordMasked: '••••••••',
                  ),
                ),
              );
            },
          ),
          SettingsTile(
            icon: Icons.format_paint,
            title: tr("theme"),
            subtitle: tr("theme_desc"),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => ThemeApp()),
              );
            },
          ),
          SettingsTile(
            icon: Icons.notifications,
            title: tr("notifications"),
            subtitle: tr("notification_desc"),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => NotificationApp()),
              );
            },
          ),
          SettingsTile(
            icon: Icons.language,
            title: tr("language"),
            subtitle: tr("select_language"),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => Language()),
              );
            },
          ),
          SettingsTile(
            icon: Icons.group_add,
            title: tr("invite"),
            subtitle: tr("invite_desc"),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => InvitePage()),
              );
            },
          ),
          const SizedBox(height: 50),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Center(
              child: GestureDetector(
                onTap: _confirmLogout,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.logout, color: Colors.redAccent),
                    const SizedBox(width: 8),
                    Text(
                      tr("logout"),
                      style: const TextStyle(
                        color: Colors.redAccent,
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
