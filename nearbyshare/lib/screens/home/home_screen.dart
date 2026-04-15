import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/chat_provider.dart';
import '../../providers/transfer_provider.dart';
import '../chat/chat_list_screen.dart';
import '../discovery/discovery_screen.dart';
import '../file_manager/file_manager_screen.dart';
import '../transfer/transfer_screen.dart';


class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  final _screens = const [
    ChatListScreen(),
    DiscoveryScreen(),
    TransferScreen(),
    FileManagerScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final chatProvider = context.watch<ChatProvider>();
    final transferProvider = context.watch<TransferProvider>();

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() => _currentIndex = index);
        },
        destinations: [
          NavigationDestination(
            icon: Badge(
              isLabelVisible: chatProvider.totalUnread > 0,
              label: Text('${chatProvider.totalUnread}'),
              child: const Icon(Icons.chat_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: chatProvider.totalUnread > 0,
              label: Text('${chatProvider.totalUnread}'),
              child: const Icon(Icons.chat),
            ),
            label: 'Chats',
          ),
          const NavigationDestination(
            icon: Icon(Icons.radar_outlined),
            selectedIcon: Icon(Icons.radar),
            label: 'Discover',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: transferProvider.hasActiveTransfers,
              label: Text('${transferProvider.activeCount}'),
              child: const Icon(Icons.swap_horiz_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: transferProvider.hasActiveTransfers,
              label: Text('${transferProvider.activeCount}'),
              child: const Icon(Icons.swap_horiz),
            ),
            label: 'Transfers',
          ),
          const NavigationDestination(
            icon: Icon(Icons.folder_outlined),
            selectedIcon: Icon(Icons.folder),
            label: 'Files',
          ),
        ],
      ),
    );
  }
}
