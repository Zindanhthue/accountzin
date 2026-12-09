import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'screens/home_screen.dart';
import 'screens/lock_screen.dart';
import 'state.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);
  final state = AppState();
  await state.init();
  runApp(KetSatApp(state: state));
}

class KetSatApp extends StatefulWidget {
  final AppState state;
  const KetSatApp({super.key, required this.state});

  @override
  State<KetSatApp> createState() => _KetSatAppState();
}

class _KetSatAppState extends State<KetSatApp> with WidgetsBindingObserver {
  bool _cover = false;
  AppState get s => widget.state;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState st) {
    // che màn hình khi vào màn hình đa nhiệm
    final cover = s.unlocked && st != AppLifecycleState.resumed;
    if (cover != _cover) setState(() => _cover = cover);
    if (st == AppLifecycleState.paused) s.onPaused();
    if (st == AppLifecycleState.resumed) s.onResumed();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) => MaterialApp(
        title: 'accountzin',
        debugShowCheckedModeBanner: false,
        navigatorKey: navKey,
        scaffoldMessengerKey: messengerKey,
        theme: buildTheme(s.palette),
        home: s.unlocked ? HomeScreen(state: s) : LockScreen(state: s),
        builder: (context, child) => Stack(
          children: [
            child ?? const SizedBox.shrink(),
            if (_cover)
              Positioned.fill(
                child: Container(
                  color: kBg,
                  alignment: Alignment.center,
                  child: const Text('🔐', style: TextStyle(fontSize: 64)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
