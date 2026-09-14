import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:leechat/core/di/service_locator.dart';
import 'package:leechat/core/theme/app_theme.dart';
import 'package:leechat/features/chat/presentation/chat_provider.dart';
import 'package:leechat/features/chat/presentation/home_screen.dart';
import 'package:leechat/features/connection/presentation/connection_provider.dart';
import 'package:leechat/features/contacts/presentation/contacts_provider.dart';
import 'package:leechat/features/identity/presentation/identity_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final sl = ServiceLocator();
  await sl.initialize();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => IdentityProvider(
            identityRepository: sl.identityRepository,
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => ContactsProvider(
            contactRepository: sl.contactRepository,
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => ConnectionProvider(
            connectionRepository: sl.connectionRepository,
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => ChatProvider(
            chatRepository: sl.chatRepository,
          ),
        ),
      ],
      child: const LeeChatApp(),
    ),
  );
}

class LeeChatApp extends StatelessWidget {
  const LeeChatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'LeeChat',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.dark,
      home: const HomeScreen(),
    );
  }
}
