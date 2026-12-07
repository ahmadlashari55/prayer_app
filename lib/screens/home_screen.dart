import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../state/app_state.dart';
import '../theme.dart';
import 'mosque_screen.dart';
import 'prayer_screen.dart';
import 'qibla_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;

  Future<void> _logout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Logout?'),
        content: const Text('You will need to login again.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Logout')),
        ],
      ),
    );
    if (ok != true) return;
    await Auth.logout();
    if (!mounted) return;
    context.read<AppState>().setUser(null);
  }

  @override
  Widget build(BuildContext context) {
    final raw = context.select<AppState, String?>((s) => s.userName) ?? '';
    final name = raw.isEmpty ? '' : raw[0].toUpperCase() + raw.substring(1);
    
    // Dark Mode Check
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 68,
        titleSpacing: 20,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Assalamu Alaikum',
                style: TextStyle(fontSize: 13, color: isDark ? Colors.white70 : AppColors.muted)),
            Text(name,
                style: const TextStyle(
                    fontSize: 21, fontWeight: FontWeight.w700)),
          ],
        ),
        actions: [
          // Naya: Theme Toggle Button
          IconButton(
            tooltip: 'Toggle Theme',
            icon: Icon(isDark ? Icons.light_mode : Icons.dark_mode),
            onPressed: () => context.read<AppState>().toggleTheme(),
          ),
          IconButton(
              tooltip: 'Logout',
              icon: const Icon(Icons.logout_rounded),
              onPressed: _logout),
          const SizedBox(width: 6),
        ],
      ),
      body: [
        const PrayerScreen(),
        const QiblaScreen(),
        const MosqueScreen(),
      ][_tab],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.access_time),
              selectedIcon: Icon(Icons.access_time_filled),
              label: 'Prayer'),
          NavigationDestination(
              icon: Icon(Icons.explore_outlined),
              selectedIcon: Icon(Icons.explore),
              label: 'Qibla'),
          NavigationDestination(
              icon: Icon(Icons.map_outlined),
              selectedIcon: Icon(Icons.map),
              label: 'Mosques'),
        ],
      ),
    );
  }
}