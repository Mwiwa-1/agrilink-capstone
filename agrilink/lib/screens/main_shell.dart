import 'package:flutter/material.dart';

/// A page with a bottom bar. Each tab shows one screen,
/// and the bar shows an icon with a text label.
class MainShell extends StatefulWidget {
  final List<Widget> pages;
  final List<NavigationDestination> destinations;

  const MainShell({
    super.key,
    required this.pages,
    required this.destinations,
  });

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _index, children: widget.pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: widget.destinations,
      ),
    );
  }
}
