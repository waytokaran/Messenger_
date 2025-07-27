import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:messenger/agora/caliing.dart';

class CallsScreen extends StatelessWidget {
  final String currentUserId = FirebaseAuth.instance.currentUser!.uid;
  final String searchQuery;

  CallsScreen({Key? key, this.searchQuery = ''}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? Colors.black : Colors.white,
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('users').snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

          final users = snapshot.data!.docs.where((doc) => doc.id != currentUserId).toList();

          // Apply search query
          final filteredUsers = users.where((doc) {
            final data = doc.data() as Map<String, dynamic>;
            final displayName = (data['displayName'] ?? '').toString().toLowerCase();
            return displayName.contains(searchQuery.toLowerCase());
          }).toList();

          if (filteredUsers.isEmpty) {
            return Center(
              child: Text(
                "No users found",
                style: TextStyle(color: isDark ? Colors.white : Colors.black54),
              ),
            );
          }

          return ListView.builder(
            itemCount: filteredUsers.length,
            itemBuilder: (context, index) {
              final userDoc = filteredUsers[index];
              final userData = userDoc.data() as Map<String, dynamic>;

              final userId = userDoc.id;
              final userName = userData['displayName'] ?? 'Unnamed User';
              final channelName = _getChannelId(currentUserId, userId);

              return ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Colors.deepPurple,
                  child: Icon(Icons.person, color: Colors.white),
                ),
                title: Text(
                  userName,
                  style: TextStyle(color: isDark ? Colors.white : Colors.black),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.call, color: Colors.greenAccent),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => CallPage(
                              channelName: channelName,
                              isVideo: false,
                            ),
                          ),
                        );
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.videocam, color: Colors.lightBlueAccent),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => CallPage(
                              channelName: channelName,
                              isVideo: true,
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  String _getChannelId(String id1, String id2) {
    final sorted = [id1, id2]..sort();
    return '${sorted[0]}_${sorted[1]}';
  }
}
