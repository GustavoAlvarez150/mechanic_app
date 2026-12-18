import 'package:flutter/material.dart';
import '../state/workshop_store.dart';
import '../theme/app_theme.dart';
import 'history_settings_screen.dart';
import 'jobs_screen.dart';
import 'products_screen.dart';
import 'quote_screen.dart';

class HomeScreen extends StatefulWidget {
  final WorkshopStore store;

  const HomeScreen({super.key, required this.store});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final screens = [
          QuoteScreen(store: widget.store),
          JobsScreen(store: widget.store),
          ProductsScreen(store: widget.store),
          HistorySettingsScreen(
            store: widget.store,
            onQuoteLoaded: () => setState(() => _selectedIndex = 0),
          ),
        ];

        final isWide = MediaQuery.sizeOf(context).width >= 820;

        if (isWide) {
          return Scaffold(
            body: Row(
              children: [
                NavigationRail(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: (i) =>
                      setState(() => _selectedIndex = i),
                  labelType: NavigationRailLabelType.all,
                  backgroundColor: Colors.white,
                  indicatorColor: AppTheme.accentOrange.withValues(alpha: 0.16),
                  selectedIconTheme:
                      const IconThemeData(color: AppTheme.accentOrange),
                  selectedLabelTextStyle: const TextStyle(
                    color: AppTheme.primarySlate,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                  leading: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppTheme.primarySlate,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.car_repair,
                        color: AppTheme.accentOrange,
                      ),
                    ),
                  ),
                  destinations: [
                    NavigationRailDestination(
                      icon: Badge(
                        isLabelVisible:
                            widget.store.activeQuote.totalItemsCount > 0,
                        label: Text(
                          '${widget.store.activeQuote.totalItemsCount}',
                        ),
                        child: const Icon(Icons.description_outlined),
                      ),
                      selectedIcon: const Icon(Icons.description),
                      label: const Text('Cotización'),
                    ),
                    const NavigationRailDestination(
                      icon: Icon(Icons.build_outlined),
                      selectedIcon: Icon(Icons.build),
                      label: Text('Trabajos'),
                    ),
                    const NavigationRailDestination(
                      icon: Icon(Icons.inventory_2_outlined),
                      selectedIcon: Icon(Icons.inventory_2),
                      label: Text('Productos'),
                    ),
                    const NavigationRailDestination(
                      icon: Icon(Icons.history_outlined),
                      selectedIcon: Icon(Icons.history),
                      label: Text('Historial'),
                    ),
                  ],
                ),
                const VerticalDivider(width: 1, color: AppTheme.cardBorder),
                Expanded(child: screens[_selectedIndex]),
              ],
            ),
          );
        }

        return Scaffold(
          body: screens[_selectedIndex],
          bottomNavigationBar: NavigationBar(
            selectedIndex: _selectedIndex,
            onDestinationSelected: (i) => setState(() => _selectedIndex = i),
            destinations: [
              NavigationDestination(
                icon: Badge(
                  isLabelVisible: widget.store.activeQuote.totalItemsCount > 0,
                  label: Text('${widget.store.activeQuote.totalItemsCount}'),
                  child: const Icon(Icons.description_outlined),
                ),
                selectedIcon: const Icon(Icons.description),
                label: 'Cotización',
              ),
              const NavigationDestination(
                icon: Icon(Icons.build_outlined),
                selectedIcon: Icon(Icons.build),
                label: 'Trabajos',
              ),
              const NavigationDestination(
                icon: Icon(Icons.inventory_2_outlined),
                selectedIcon: Icon(Icons.inventory_2),
                label: 'Productos',
              ),
              const NavigationDestination(
                icon: Icon(Icons.history_outlined),
                selectedIcon: Icon(Icons.history),
                label: 'Historial',
              ),
            ],
          ),
        );
      },
    );
  }
}
