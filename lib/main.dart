import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show LicenseEntryWithLineBreaks, LicenseRegistry;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'l10n/l10n.dart';
import 'screens/home.dart';
import 'screens/lock.dart';
import 'state.dart';
import 'theme.dart';

const screenshotFrames = 120;

Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(['Outfit'], await rootBundle.loadString('assets/fonts/Outfit-OFL.txt'));
  });
  final i = args.indexOf('--screenshot');
  final shotPath = (i >= 0 && i + 1 < args.length) ? args[i + 1] : null;
  final state = AppState();
  await state.init(screenshotDemo: shotPath != null);
  runApp(NummiApp(state: state, screenshotPath: shotPath));
}

class NummiApp extends StatefulWidget {
  final AppState state;
  final String? screenshotPath;
  const NummiApp({super.key, required this.state, this.screenshotPath});

  @override
  State<NummiApp> createState() => _NummiAppState();
}

class _NummiAppState extends State<NummiApp> with WidgetsBindingObserver {
  final _boundary = GlobalKey();
  final _messenger = GlobalKey<ScaffoldMessengerState>();
  StreamSubscription? _sub;
  int _frames = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _sub = widget.state.messages.stream.listen((m) {
      _messenger.currentState?.showSnackBar(SnackBar(
        content: Text(m.$1),
        backgroundColor: m.$2 ? expenseColor : null,
        behavior: SnackBarBehavior.floating,
      ));
    });
    if (widget.screenshotPath != null) {
      SchedulerBinding.instance.addPostFrameCallback(_countFrame);
    }
  }

  void _countFrame(Duration _) {
    _frames++;
    if (_frames >= screenshotFrames) {
      _capture();
      return;
    }
    SchedulerBinding.instance.addPostFrameCallback(_countFrame);
    SchedulerBinding.instance.scheduleFrame();
  }

  Future<void> _capture() async {
    try {
      final ro = _boundary.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final image = await ro.toImage(pixelRatio: 1.0);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final f = File(widget.screenshotPath!);
      await f.parent.create(recursive: true);
      await f.writeAsBytes(bytes!.buffer.asUint8List(), flush: true);
      debugPrint('screenshot saved to ${f.path}');
      exit(0);
    } catch (e) {
      debugPrint('screenshot failed: $e');
      exit(1);
    }
  }

  @override
  void didChangeLocales(List<Locale>? locales) => widget.state.phoneLocaleChanged();

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.paused || s == AppLifecycleState.hidden) widget.state.paused();
    if (s == AppLifecycleState.resumed) widget.state.resumed();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    return RepaintBoundary(
      key: _boundary,
      child: ListenableBuilder(
        listenable: state,
        builder: (context, _) => MaterialApp(
          onGenerateTitle: (c) => c.l10n.appTitle,
          debugShowCheckedModeBanner: false,
          scaffoldMessengerKey: _messenger,
          theme: buildTheme(Brightness.light),
          darkTheme: buildTheme(Brightness.dark),
          themeMode: widget.screenshotPath != null ? ThemeMode.light : state.data.settings.themeMode,
          locale: state.locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Listener(
            behavior: HitTestBehavior.translucent,
            onPointerDown: (_) => state.touch(),
            child: switch (state.gate) {
              Gate.loading => const Scaffold(body: Center(child: CircularProgressIndicator())),
              Gate.onboarding => OnboardingScreen(state: state),
              Gate.locked => LockScreen(state: state),
              Gate.open => HomeShell(state: state),
            },
          ),
        ),
      ),
    );
  }
}
