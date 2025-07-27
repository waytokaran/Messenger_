import 'package:flutter/material.dart';
import 'package:google_nav_bar/google_nav_bar.dart';
import 'package:messenger/homepage/homepage.dart';
import 'package:messenger/homepage/chatpage.dart';
import 'package:messenger/homepage/callpage.dart';
import 'package:messenger/homepage/settingpage.dart';
import 'package:messenger/homepage/camera/camera.dart';
import 'package:easy_localization/easy_localization.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> with WidgetsBindingObserver {
  final GlobalKey<HomePageState> homeKey = GlobalKey<HomePageState>();
  final GlobalKey<HomePageState> chatKey = GlobalKey<HomePageState>();

  bool _isSelectionMode = false;
  Set<String> selectedChatIds = {};
  int _selectedIndex = 0;

  bool _isSearching = false;
  String _searchQuery = '';
  bool _keyboardVisible = false;

  final List<int> _navigationStack = [0]; // Stack to track tab history

  void _deleteSelectedChats() {
    if (_selectedIndex == 0) {
      homeKey.currentState?.deleteSelectedChats();
    } else if (_selectedIndex == 1) {
      chatKey.currentState?.deleteSelectedChats();
    }

    setState(() {
      _isSelectionMode = false;
      selectedChatIds.clear();
    });
  }

  void _cancelSelection() {
    if (_selectedIndex == 0) {
      homeKey.currentState?.clearSelection();
    } else if (_selectedIndex == 1) {
      chatKey.currentState?.clearSelection();
    }

    setState(() {
      _isSelectionMode = false;
      selectedChatIds.clear();
    });
  }

  String _getPageTitle(int index) {
    switch (index) {
      case 0:
        return tr('home');
      case 1:
        return tr('chat');
      case 2:
        return tr('call');
      case 3:
        return tr('settings');
      default:
        return tr('app_name');
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeMetrics() {
    final bottomInset = WidgetsBinding.instance.window.viewInsets.bottom;
    final isKeyboardVisible = bottomInset > 0.0;
    if (_keyboardVisible != isKeyboardVisible) {
      setState(() {
        _keyboardVisible = isKeyboardVisible;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    final isTablet = screenWidth > 600;

    final horizontalPadding = screenWidth * 0.04;
    final verticalPadding = screenHeight * 0.015;
    final iconSize = isTablet ? 34.0 : 28.0;
    final tabFontSize = isTablet ? 18.0 : 14.0;

    final List<Widget> pages = [
      HomePage(
        key: homeKey,
        filterType: 'all',
        searchQuery: _searchQuery,
        onSelectionChanged: (isSelecting) {
          setState(() {
            _isSelectionMode = isSelecting;
          });
        },
        onChatSelected: (chatId) {
          setState(() {
            selectedChatIds =
                Set.from(homeKey.currentState?.selectedChats ?? {});
            _isSelectionMode = selectedChatIds.isNotEmpty;
          });
        },
      ),
      ChatPage(
        key: const ValueKey('chatPage'),
        homeKey: chatKey,
        filterType: 'personal',
        searchQuery: _searchQuery,
        onSelectionChanged: (isSelecting) {
          setState(() {
            _isSelectionMode = isSelecting;
          });
        },
        onChatSelected: (chatId) {
          setState(() {
            selectedChatIds =
                Set.from(chatKey.currentState?.selectedChats ?? {});
            _isSelectionMode = selectedChatIds.isNotEmpty;
          });
        },
      ),
      CallsScreen(searchQuery: _searchQuery),
      const SettingsPage(),
    ];

    return WillPopScope(
      onWillPop: () async {
        if (_isSelectionMode) {
          _cancelSelection();
          return false;
        }

        if (_navigationStack.length > 1) {
          setState(() {
            _navigationStack.removeLast();
            _selectedIndex = _navigationStack.last;
          });
          return false;
        }

        return true; // Exit the app
      },
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        appBar: AppBar(
          backgroundColor: theme.appBarTheme.backgroundColor,
          elevation: 2,
          foregroundColor: theme.appBarTheme.foregroundColor,
          leading: _isSelectionMode
              ? IconButton(
            icon: const Icon(Icons.close),
            onPressed: _cancelSelection,
          )
              : null,
          title: _isSelectionMode
              ? Text("${selectedChatIds.length} ${tr('selected')}")
              : _isSearching
              ? TextField(
            autofocus: true,
            decoration: const InputDecoration(
              hintText: 'Search chats or groups...',
              border: InputBorder.none,
              hintStyle: TextStyle(color: Colors.white70),
            ),
            style: TextStyle(
              color: isDark ? Colors.white : Colors.black,
              fontSize: 18,
            ),
            onChanged: (value) {
              setState(() {
                _searchQuery = value;
              });
            },
          )
              : Text(_getPageTitle(_selectedIndex)),
          actions: _isSelectionMode
              ? [
            IconButton(
              icon: const Icon(Icons.delete),
              onPressed: _deleteSelectedChats,
            ),
          ]
              : [
            if ((_selectedIndex == 0 || _selectedIndex == 1) &&
                !_isSearching)
              IconButton(
                icon: const Icon(Icons.camera_alt),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const CameraScreen()),
                  );
                },
              ),
            if (_selectedIndex != 3)
              IconButton(
                icon: Icon(_isSearching ? Icons.close : Icons.search),
                onPressed: () {
                  setState(() {
                    _isSearching = !_isSearching;
                    if (!_isSearching) _searchQuery = '';
                  });
                },
              ),
          ],
        ),
        body: pages[_selectedIndex],
        bottomNavigationBar: _keyboardVisible
            ? const SizedBox.shrink()
            : SafeArea(
          child: Padding(
            padding: EdgeInsets.only(
              left: horizontalPadding,
              right: horizontalPadding,
              bottom: 20,
              top: verticalPadding,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(25),
              child: Container(
                decoration: BoxDecoration(
                  color:
                  isDark ? Colors.grey[850] : Colors.grey[200],
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black12,
                      blurRadius: 10,
                      offset: Offset(0, -2),
                    ),
                  ],
                ),
                child: SizedBox(
                  height: 70,
                  child: GNav(
                    selectedIndex: _selectedIndex,
                    onTabChange: (index) {
                      setState(() {
                        _isSelectionMode = false;
                        selectedChatIds.clear();
                        _isSearching = false;
                        _searchQuery = '';

                        // Add to stack only if not last or same tab
                        if (_navigationStack.isEmpty ||
                            _navigationStack.last != index) {
                          if (index == 0) {
                            _navigationStack.clear(); // Home clears stack
                          }
                          _navigationStack.add(index);
                        }

                        _selectedIndex = index;
                      });
                    },
                    backgroundColor: Colors.transparent,
                    tabBackgroundColor: isDark
                        ? Colors.grey[700]!
                        : Colors.grey.shade300,
                    iconSize: iconSize,
                    gap: 8,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 20),
                    tabs: [
                      GButton(
                        icon: Icons.home,
                        text: tr('home'),
                        textStyle:
                        TextStyle(fontSize: tabFontSize),
                      ),
                      GButton(
                        icon: Icons.chat,
                        text: tr('chat'),
                        textStyle:
                        TextStyle(fontSize: tabFontSize),
                      ),
                      GButton(
                        icon: Icons.call,
                        text: tr('call'),
                        textStyle:
                        TextStyle(fontSize: tabFontSize),
                      ),
                      GButton(
                        icon: Icons.settings,
                        text: tr('settings'),
                        textStyle:
                        TextStyle(fontSize: tabFontSize),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
