import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/app_provider.dart';
import 'providers/chat_provider.dart';
import 'providers/discovery_provider.dart';
import 'providers/transfer_provider.dart';
import 'screens/home/home_screen.dart';
import 'screens/chat/chat_screen.dart';
import 'screens/settings/settings_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final appProvider = AppProvider();
  await appProvider.initialize();

  runApp(NearbyShareApp(appProvider: appProvider));
}

class NearbyShareApp extends StatelessWidget {
  final AppProvider appProvider;

  const NearbyShareApp({super.key, required this.appProvider});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: appProvider),
        ChangeNotifierProvider(create: (_) => DiscoveryProvider()),
        ChangeNotifierProvider(create: (_) => ChatProvider()),
        ChangeNotifierProvider(create: (_) => TransferProvider()),
      ],
      child: Consumer<AppProvider>(
        builder: (context, app, _) {
          return MaterialApp(
            title: 'NearbyShare',
            debugShowCheckedModeBanner: false,
            theme: app.lightTheme,
            darkTheme: app.darkTheme,
            themeMode: app.themeMode,
            initialRoute: '/',
            onGenerateRoute: (settings) {
              switch (settings.name) {
                case '/':
                  return MaterialPageRoute(
                    builder: (_) => const HomeScreen(),
                  );
                case '/chat':
                  final chatId = settings.arguments as String;
                  return MaterialPageRoute(
                    builder: (_) => ChatScreen(chatId: chatId),
                  );
                case '/settings':
                  return MaterialPageRoute(
                    builder: (_) => const SettingsScreen(),
                  );
                default:
                  return MaterialPageRoute(
                    builder: (_) => const HomeScreen(),
                  );
              }
            },
          );
        },
      ),
    );
  }
}
