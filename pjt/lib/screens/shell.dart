import 'package:flutter/material.dart';
import '../pixel.dart';
import 'category_screen.dart';
import '../models.dart';
import 'dashboard.dart';
import 'profile_screen.dart';
import 'register_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _i = 0;

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      DashboardScreen(onGoTo: (i) => setState(() => _i = i)),
      const CategoryScreen(category: Cat.gov),
      const CategoryScreen(category: Cat.private),
      const CategoryScreen(category: Cat.other),
      const RegisterScreen(),
      const ProfileScreen(),
    ];
    const items = [
      ('Home', 'house'),
      ('Gov', 'gov'),
      ('Private', 'briefcase'),
      ('Other', 'star'),
      ('Register', 'grid'),
      ('Me', 'smile'),
    ];
    return Scaffold(
      body: IndexedStack(index: _i, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _i,
        onDestinationSelected: (i) => setState(() => _i = i),
        destinations: [
          for (final it in items)
            NavigationDestination(
              icon: PixelArt(it.$2, size: 24, grayscale: true),
              selectedIcon: PixelArt(it.$2, size: 28),
              label: it.$1,
            ),
        ],
      ),
    );
  }
}
