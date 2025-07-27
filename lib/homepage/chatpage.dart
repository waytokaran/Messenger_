import 'package:flutter/material.dart';
import 'package:messenger/homepage/homepage.dart';

class ChatPage extends StatelessWidget {
  final String filterType;
  final String searchQuery;
  final void Function(bool isSelecting)? onSelectionChanged;
  final void Function(String chatId)? onChatSelected;
  final GlobalKey<HomePageState>? homeKey;

  const ChatPage({
    super.key,
    required this.filterType,
    this.searchQuery = '',
    this.onSelectionChanged,
    this.onChatSelected,
    this.homeKey,
  });

  @override
  Widget build(BuildContext context) {
    return HomePage(
      key: homeKey,
      filterType: filterType,
      searchQuery: searchQuery,
      onSelectionChanged: onSelectionChanged,
      onChatSelected: onChatSelected,
    );
  }
}
