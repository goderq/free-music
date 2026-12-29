import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'screens/favorites_screen.dart';
import 'screens/home_screen.dart';
import 'screens/offline_screen.dart';
import 'screens/playlists_screen.dart';
import 'screens/search_screen.dart';
import 'services/offline_cache.dart';
import 'services/player_handler.dart';
import 'state/library.dart';
import 'widgets/mini_player.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(
      [DeviceOrientation.portraitUp, DeviceOrientation.portraitDown]);
  await initPlayer();

  final library = Library();
  await library.load();

  final offline = OfflineCache.instance;
  await offline.init();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: library),
        ChangeNotifierProvider.value(value: offline),
      ],
      child: const FreeMusicApp(),
    ),
  );
}

class FreeMusicApp extends StatelessWidget {
  const FreeMusicApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Free Music',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF121216),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF7C5CFF),
          brightness: Brightness.dark,
          surface: const Color(0xFF121216),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF121216),
          foregroundColor: Colors.white,
          elevation: 0,
        ),
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: Color(0xFF16161B),
          selectedItemColor: Color(0xFF7C5CFF),
          unselectedItemColor: Colors.white38,
          type: BottomNavigationBarType.fixed,
        ),
      ),
      home: const RootScreen(),
    );
  }
}

class RootScreen extends StatefulWidget {
  const RootScreen({super.key});

  @override
  State<RootScreen> createState() => _RootScreenState();
}

class _RootScreenState extends State<RootScreen> {
  int _tab = 0;

  static const _titles = ['Каталог', 'Поиск', 'Избранное', 'Плейлисты', 'Офлайн'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_tab],
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        centerTitle: false,
      ),
      body: Column(
        children: [
          Expanded(
            child: IndexedStack(
              index: _tab,
              children: const [
                HomeScreen(),
                SearchScreen(),
                FavoritesScreen(),
                PlaylistsScreen(),
                OfflineScreen(),
              ],
            ),
          ),
          const MiniPlayer(),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _tab,
        onTap: (i) => setState(() => _tab = i),
        items: const [
          BottomNavigationBarItem(
              icon: Icon(Icons.explore_outlined), label: 'Каталог'),
          BottomNavigationBarItem(
              icon: Icon(Icons.search), label: 'Поиск'),
          BottomNavigationBarItem(
              icon: Icon(Icons.favorite_border), label: 'Избранное'),
          BottomNavigationBarItem(
              icon: Icon(Icons.queue_music), label: 'Плейлисты'),
          BottomNavigationBarItem(
              icon: Icon(Icons.download_for_offline_outlined),
              label: 'Офлайн'),
        ],
      ),
    );
  }
}
