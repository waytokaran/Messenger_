import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class CreateGroupChatScreen extends StatefulWidget {
  const CreateGroupChatScreen({super.key});

  @override
  State<CreateGroupChatScreen> createState() => _CreateGroupChatScreenState();
}

class _CreateGroupChatScreenState extends State<CreateGroupChatScreen> {
  final TextEditingController _groupNameController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();

  final currentUser = FirebaseAuth.instance.currentUser!;
  final Set<String> selectedUserIds = {};
  final Set<String> adminUserIds = {};

  bool _isSearching = false;
  List<Map<String, dynamic>> _searchResults = [];
  List<Map<String, dynamic>> _allUsers = [];

  @override
  void initState() {
    super.initState();
    adminUserIds.add(currentUser.uid);
    _fetchUsersOnce();
  }

  Future<void> _fetchUsersOnce() async {
    final snapshot = await FirebaseFirestore.instance
        .collection('users')
        .where('uid', isNotEqualTo: currentUser.uid)
        .get();

    final users = snapshot.docs.map((doc) {
      final data = doc.data();
      return {
        'uid': data['uid'],
        'displayName': data['displayName'] ?? '',
        'email': data['email'] ?? '',
      };
    }).toList();

    setState(() {
      _allUsers = users;
    });
  }

  void _searchUsers(String query) {
    final filtered = _allUsers.where((user) {
      final name = (user['displayName'] ?? '').toLowerCase();
      final email = (user['email'] ?? '').toLowerCase();
      return name.contains(query.toLowerCase()) ||
          email.contains(query.toLowerCase());
    }).toList();

    setState(() => _searchResults = filtered);
  }

  void _showAdminSelectionDialog(List<Map<String, dynamic>> selectedUsers) async {
    final others = selectedUsers.where((u) => u['uid'] != currentUser.uid).toList();
    final selectedAdmins = <String>{};

    if (others.isEmpty) {
      _createGroup();
      return;
    }

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Select up to 2 additional admins (optional)'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: others.length,
            itemBuilder: (ctx, index) {
              final user = others[index];
              final uid = user['uid'];
              final name = user['displayName'] ?? 'No Name';

              return StatefulBuilder(
                builder: (context, setState) {
                  return CheckboxListTile(
                    title: Text(name),
                    value: selectedAdmins.contains(uid),
                    onChanged: (selected) {
                      setState(() {
                        if (selected == true && selectedAdmins.length < 2) {
                          selectedAdmins.add(uid);
                        } else {
                          selectedAdmins.remove(uid);
                        }
                      });
                    },
                  );
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _createGroup();
            },
            child: const Text('Skip'),
          ),
          ElevatedButton(
            onPressed: () {
              adminUserIds.addAll(selectedAdmins);
              Navigator.pop(ctx);
              _createGroup();
            },
            child: const Text('Create Group'),
          ),
        ],
      ),
    );
  }

  void _createGroup() async {
    final groupName = _groupNameController.text.trim();
    if (groupName.isEmpty || selectedUserIds.isEmpty) return;

    if (selectedUserIds.length > 49) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Group can’t have more than 50 members.')),
      );
      return;
    }

    final allMemberIds = [...selectedUserIds, currentUser.uid];
    final now = Timestamp.now();
    final initialMessage = 'Group created';

    final groupRef =
    await FirebaseFirestore.instance.collection('group_chats').add({
      'groupName': groupName,
      'members': allMemberIds,
      'admins': adminUserIds.toList(),
      'createdBy': currentUser.uid,
      'createdAt': now,
      'lastChat': now,
      'lastMessage': initialMessage,
    });

    final groupId = groupRef.id;

    for (final uid in allMemberIds) {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('recent_chats')
          .doc(groupId)
          .set({
        'id': groupId,
        'type': 'group',
        'lastChat': now,
        'lastMessage': initialMessage,
      });
    }

    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top),
        child: Scaffold(
          appBar: AppBar(
            leadingWidth: 40,
            backgroundColor: Colors.white,
            elevation: 2,
            foregroundColor: Colors.black,
            leading: _isSearching
                ? IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () {
                setState(() {
                  _isSearching = false;
                  _searchController.clear();
                  _searchResults.clear();
                });
              },
            )
                : null,
            title: _isSearching
                ? TextField(
              controller: _searchController,
              autofocus: true,
              onChanged: _searchUsers,
              decoration: const InputDecoration(
                hintText: 'Search users...',
                border: InputBorder.none,
              ),
              style: const TextStyle(color: Colors.black, fontSize: 18),
            )
                : const Text('Create Group'),
            actions: !_isSearching
                ? [
              IconButton(
                icon: const Icon(Icons.search),
                onPressed: () {
                  setState(() {
                    _isSearching = true;
                  });
                },
              ),
            ]
                : null,
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12.0),
                child: TextField(
                  controller: _groupNameController,
                  decoration: const InputDecoration(
                    labelText: 'Group Name',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              Expanded(
                child: _isSearching
                    ? ListView.builder(
                  itemCount: _searchResults.length,
                  itemBuilder: (ctx, index) {
                    final user = _searchResults[index];
                    final uid = user['uid'];
                    final isSelected = selectedUserIds.contains(uid);

                    return CheckboxListTile(
                      title: Text(user['displayName'] ?? 'No Name'),
                      subtitle: Text(user['email'] ?? ''),
                      value: isSelected,
                      onChanged: (selected) {
                        setState(() {
                          if (selected == true) {
                            selectedUserIds.add(uid);
                          } else {
                            selectedUserIds.remove(uid);
                          }
                        });
                      },
                    );
                  },
                )
                    : ListView.builder(
                  itemCount: _allUsers.length,
                  itemBuilder: (ctx, index) {
                    final user = _allUsers[index];
                    final uid = user['uid'];
                    final isSelected = selectedUserIds.contains(uid);

                    return CheckboxListTile(
                      title: Text(user['displayName'] ?? 'No Name'),
                      subtitle: Text(user['email'] ?? ''),
                      value: isSelected,
                      onChanged: (selected) {
                        setState(() {
                          if (selected == true) {
                            selectedUserIds.add(uid);
                          } else {
                            selectedUserIds.remove(uid);
                          }
                        });
                      },
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12.0),
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.check),
                  label: const Text('Next'),
                  onPressed: () async {
                    if (_groupNameController.text.trim().isNotEmpty &&
                        selectedUserIds.isNotEmpty) {
                      final userDocs = await FirebaseFirestore.instance
                          .collection('users')
                          .where('uid', whereIn: selectedUserIds.toList())
                          .get();

                      final selectedUsers = userDocs.docs.map((doc) {
                        final data = doc.data();
                        return {
                          'uid': data['uid'],
                          'displayName': data['displayName'] ?? '',
                        };
                      }).toList();

                      selectedUsers.insert(0, {
                        'uid': currentUser.uid,
                        'displayName': currentUser.displayName ?? 'You',
                      });

                      _showAdminSelectionDialog(selectedUsers);
                    }
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}



