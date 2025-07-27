import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:messenger/utils/chat_utils.dart';
import 'package:messenger/homepage/groupandchat/personal_chat_screen.dart';

class StartNewChatScreen extends StatefulWidget {
  const StartNewChatScreen({super.key});

  @override
  State<StartNewChatScreen> createState() => _StartNewChatScreenState();
}

class _StartNewChatScreenState extends State<StartNewChatScreen> {
  final String currentUid = FirebaseAuth.instance.currentUser!.uid;

  Future<List<DocumentSnapshot>> fetchAvailableUsers() async {
    final allUsers = await FirebaseFirestore.instance.collection('users').get();

    final recentChats = await FirebaseFirestore.instance
        .collection('users')
        .doc(currentUid)
        .collection('recent_chats')
        .get();

    final recentIds = recentChats.docs.map((doc) => doc.id).toSet();

    return allUsers.docs.where((userDoc) {
      return userDoc.id != currentUid && !recentIds.contains(userDoc.id);
    }).toList();
  }

  void openChat(DocumentSnapshot user) {
    final String otherUid = user.id;
    final String chatId = generateChatId(currentUid, otherUid);
    final otherName = user['displayName'] ?? 'User';

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PersonalChatScreen(
          chatId: chatId,
          currentUserId: currentUid,
          otherUserId: otherUid,
          otherUserName: otherName,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Start New Chat")),
      body: FutureBuilder<List<DocumentSnapshot>>(
        future: fetchAvailableUsers(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final users = snapshot.data ?? [];

          if (users.isEmpty) {
            return const Center(child: Text("No users available to chat."));
          }

          return ListView.builder(
            itemCount: users.length,
            itemBuilder: (context, index) {
              final user = users[index];
              final data = user.data() as Map<String, dynamic>?;

              if (data == null) return const SizedBox();

              final displayName = data['displayName'] ?? 'No Name';
              final email = data['email'] ?? '';
              final photo = data['photoURL'] ?? '';

              return ListTile(
                leading: photo.isNotEmpty
                    ? CircleAvatar(backgroundImage: NetworkImage(photo))
                    : CircleAvatar(child: Text(displayName[0])),
                title: Text(displayName),
                subtitle: Text(email),
                onTap: () => openChat(user),
              );
            },
          );
        },
      ),
    );
  }
}
