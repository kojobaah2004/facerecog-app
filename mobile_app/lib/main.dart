import 'package:flutter/material.dart';

import 'models/recognition_result.dart';
import 'screens/camera_screen.dart';
import 'screens/history_screen.dart';
import 'screens/home_screen.dart';
import 'services/history_service.dart';

void main() {
  runApp(const FaceRecognitionApp());
}

class FaceRecognitionApp extends StatelessWidget {
  const FaceRecognitionApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "Face Recognition System",
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0B0F19),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF22C55E),
          secondary: Color(0xFF3B82F6),
          surface: Color(0xFF121827),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF0B0F19),
          elevation: 0,
        ),
      ),
      home: const MainShell(),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;
  List<RecognitionRecord> _history = [];

  @override
  void initState() {
    super.initState();
    _reloadHistory();
  }

  Future<void> _reloadHistory() async {
    final loaded = await HistoryService.loadHistory();
    if (mounted) {
      setState(() => _history = loaded);
    }
  }

  Future<void> _clearHistory() async {
    await HistoryService.clearHistory();
    await _reloadHistory();
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(onHistoryUpdated: _reloadHistory),
      CameraScreen(onHistoryUpdated: _reloadHistory),
      HistoryScreen(
        records: _history,
        onClearHistory: _clearHistory,
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Face Recognition System",
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: pages,
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: const Color(0xFF121827),
        indicatorColor: const Color(0x3322C55E),
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home, color: Color(0xFF22C55E)),
            label: "Home",
          ),
          NavigationDestination(
            icon: Icon(Icons.camera_alt_outlined),
            selectedIcon: Icon(Icons.camera_alt, color: Color(0xFF22C55E)),
            label: "Camera",
          ),
          NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history, color: Color(0xFF22C55E)),
            label: "History",
          ),
        ],
      ),
    );
  }
}
