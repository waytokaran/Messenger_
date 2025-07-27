  import 'package:flutter/material.dart';
  import 'package:firebase_auth/firebase_auth.dart';
  import 'package:cloud_firestore/cloud_firestore.dart';
  import 'package:flutter_speed_dial/flutter_speed_dial.dart';
  import 'package:easy_localization/easy_localization.dart';

  // pages
  import 'package:messenger/homepage/groupandchat/personal_chat_screen.dart';
  import 'package:messenger/homepage/groupandchat/create_group_chat_sacreen.dart';
  import 'package:messenger/homepage/groupandchat/new_chat_sacreen.dart';
  import 'package:messenger/homepage/groupandchat/group_caht_sacreen.dart';
  import 'package:messenger/utils/chat_utils.dart';

  class HomePage extends StatefulWidget {
    final void Function(bool isSelecting)? onSelectionChanged;
    final void Function(String chatId)? onChatSelected;
    final String filterType;
    final String searchQuery;

    const HomePage({
      super.key,
      this.onSelectionChanged,
      this.onChatSelected,
      this.filterType = 'all',
      this.searchQuery = '',
    });

    @override
    HomePageState createState() => HomePageState();
  }

  class HomePageState extends State<HomePage> {
    final currentUser = FirebaseAuth.instance.currentUser!;
    Set<String> selectedChats = {};
    bool isSelectionMode = false;
    DateTime refreshTrigger = DateTime.now();

    void _toggleSelection(String chatId) {
      setState(() {
        if (selectedChats.contains(chatId)) {
          selectedChats.remove(chatId);
        } else {
          selectedChats.add(chatId);
        }
        isSelectionMode = selectedChats.isNotEmpty;
      });

      widget.onSelectionChanged?.call(isSelectionMode);
      widget.onChatSelected?.call(chatId);
    }

    /// ✅ New method to clear selection when ❌ is tapped
    void clearSelection() {
      setState(() {
        selectedChats.clear();
        isSelectionMode = false;
      });
      widget.onSelectionChanged?.call(false);
    }

    Future<void> deleteSelectedChats() async {
      final uid = currentUser.uid;

      for (final chatId in selectedChats) {
        try {
          final groupDoc = await FirebaseFirestore.instance
              .collection('group_chats')
              .doc(chatId)
              .get();

          if (groupDoc.exists) {
            await groupDoc.reference.update({
              'members': FieldValue.arrayRemove([uid]),
              'admins': FieldValue.arrayRemove([uid]),
            });
          } else {
            final privateChatId = generateChatId(uid, chatId);

            final messagesRef = FirebaseFirestore.instance
                .collection('private_chats')
                .doc(privateChatId)
                .collection('messages');

            final messages = await messagesRef.get();
            for (final msg in messages.docs) {
              await msg.reference.delete();
            }

            await FirebaseFirestore.instance
                .collection('private_chats')
                .doc(privateChatId)
                .delete();

            await FirebaseFirestore.instance
                .collection('users')
                .doc(uid)
                .collection('recent_chats')
                .doc(chatId)
                .delete();

            await FirebaseFirestore.instance
                .collection('users')
                .doc(chatId)
                .collection('recent_chats')
                .doc(uid)
                .delete();
          }
        } catch (e) {
          print("❌ Error deleting chat $chatId: $e");
        }
      }

      setState(() {
        selectedChats.clear();
        isSelectionMode = false;
        refreshTrigger = DateTime.now();
      });

      widget.onSelectionChanged?.call(false);
    }

    Future<List<Map<String, dynamic>>> getRecentPrivateChats() async {
      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser.uid)
          .collection('recent_chats')
          .get();

      final futures = snapshot.docs.map((doc) async {
        final chatData = doc.data();
        final id = doc.id;

        if (chatData['type'] == 'group') return null;

        final userDoc =
        await FirebaseFirestore.instance.collection('users').doc(id).get();

        if (!userDoc.exists) return null;

        final user = userDoc.data()!;
        return {
          'id': id,
          'name': user['displayName'],
          'photoURL': user['photoURL'],
          'type': 'private',
          'email': user['email'],
          'lastChat': chatData['lastChat'],
          'lastMessage': chatData['lastMessage'],
        };
      });

      final results = await Future.wait(futures);
      return results.whereType<Map<String, dynamic>>().toList();
    }

    Future<List<Map<String, dynamic>>> getUserGroups() async {
      final snapshot = await FirebaseFirestore.instance
          .collection('group_chats')
          .where('members', arrayContains: currentUser.uid)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          'name': data['groupName'] ?? 'Unnamed Group',
          'type': 'group',
          'lastChat': data['lastChat'] ?? data['createdAt'],
          'lastMessage': data['lastMessage'] ?? '',
        };
      }).toList();
    }

    @override
    Widget build(BuildContext context) {
      return Scaffold(
        resizeToAvoidBottomInset: true,
        body: FutureBuilder<List<dynamic>>(
          key: ValueKey(refreshTrigger),
          future: Future.wait([
            getRecentPrivateChats(),
            getUserGroups(),
          ]),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            final privateChats = snapshot.data?[0] ?? [];
            final groupChats = snapshot.data?[1] ?? [];
            List combined;
            if (widget.filterType == 'personal') {
              combined = [...privateChats];
            } else {
              combined = [...privateChats, ...groupChats];
            }

            combined.sort((a, b) {
              final aTime = a['lastChat'] ?? Timestamp(0, 0);
              final bTime = b['lastChat'] ?? Timestamp(0, 0);
              return (bTime as Timestamp).compareTo(aTime as Timestamp);
            });

            if (widget.searchQuery.isNotEmpty) {
              final query = widget.searchQuery.toLowerCase();
              combined = combined.where((chat) {
                final name = (chat['name'] ?? '').toString().toLowerCase();
                final lastMsg =
                (chat['lastMessage'] ?? '').toString().toLowerCase();
                return name.contains(query) || lastMsg.contains(query);
              }).toList();
            }

            if (combined.isEmpty) {
              return Center(child: Text("no_chats_yet".tr()));
            }

            return ListView.builder(
              itemCount: combined.length,
              itemBuilder: (context, index) {
                final chat = combined[index];
                final isSelected = selectedChats.contains(chat['id']);
                final isGroup = chat['type'] == 'group';

                return GestureDetector(
                  onLongPress: () => _toggleSelection(chat['id']),
                  onTap: () {
                    if (isSelectionMode) {
                      _toggleSelection(chat['id']);
                    } else {
                      if (isGroup) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => GroupChatScreen(
                              chatId: chat['id'],
                              groupName: chat['name'],
                            ),
                          ),
                        );
                      } else {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => PersonalChatScreen(
                              chatId: generateChatId(
                                  currentUser.uid, chat['id']),
                              currentUserId: currentUser.uid,
                              otherUserId: chat['id'],
                              otherUserName: chat['name'],
                            ),
                          ),
                        );
                      }
                    }
                  },
                  child: Container(
                    color: isSelected
                        ? Colors.deepPurple.withOpacity(0.15)
                        : Colors.transparent,
                    child: ListTile(
                      leading: isGroup
                          ? const CircleAvatar(child: Icon(Icons.group))
                          : CircleAvatar(
                        backgroundImage: chat['photoURL'] != null &&
                            chat['photoURL'] != ''
                            ? NetworkImage(chat['photoURL'])
                            : null,
                        child: chat['photoURL'] == null ||
                            chat['photoURL'] == ''
                            ? Text(chat['name'][0])
                            : null,
                      ),
                      title: Text(chat['name'] ?? ''),
                      subtitle: Text(
                        chat['lastMessage'] ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color:
                          Theme.of(context).brightness == Brightness.dark
                              ? Colors.white70
                              : Colors.black87,
                        ),
                      ),
                      trailing: isSelected
                          ? const Icon(Icons.check_circle,
                          color: Colors.deepPurple)
                          : null,
                    ),
                  ),
                );
              },
            );
          },
        ),
        floatingActionButton: SpeedDial(
          icon: Icons.add,
          backgroundColor: const Color(0xFFCE93D8),
          children: [
            SpeedDialChild(
              child: const Icon(Icons.chat),
              label: 'new_chat'.tr(),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (context) => StartNewChatScreen()),
                );
              },
            ),
            SpeedDialChild(
              child: const Icon(Icons.group_add),
              label: 'new_group'.tr(),
              onTap: () => showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                builder: (_) => const CreateGroupChatScreen(),
              ),
            ),
          ],
        ),
      );
    }
  }
