import 'package:flutter/material.dart';
import 'screens/home_screen.dart';
import 'state/workshop_store.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MechanicQuoteApp());
}

class MechanicQuoteApp extends StatefulWidget {
  final WorkshopStore? store;

  const MechanicQuoteApp({super.key, this.store});

  @override
  State<MechanicQuoteApp> createState() => _MechanicQuoteAppState();
}

class _MechanicQuoteAppState extends State<MechanicQuoteApp> {
  late final WorkshopStore _store;

  @override
  void initState() {
    super.initState();
    _store = widget.store ?? WorkshopStore();
    _store.init();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TallerPro - Cotizador Mecánico',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(),
      home: HomeScreen(store: _store),
    );
  }
}
