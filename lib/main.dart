import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'data/levels.dart';
import 'data/story_data.dart';
import 'game/lal_bir_game.dart';
import 'screens/hud.dart';
import 'screens/menu_screens.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Strict landscape only
  await SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  runApp(MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'লাল বীর',
    theme: ThemeData(useMaterial3: true, brightness: Brightness.dark, colorSchemeSeed: Colors.red),
    home: const Root(),
  ));
}

enum Scr { menu, levels, story, game }

class Root extends StatefulWidget {
  const Root({super.key});
  @override
  State<Root> createState() => _RootState();
}

class _RootState extends State<Root> {
  Scr scr = Scr.menu;
  int level = 0, unlocked = 1, attempt = 0;
  List<StoryBeat> beats = const [];
  VoidCallback? afterStory;
  LalBirGame? game;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) => setState(() => unlocked = p.getInt('unlocked') ?? 1));
  }

  void _unlock(int n) {
    n = n.clamp(1, Levels.all.length);
    if (n > unlocked) {
      setState(() => unlocked = n);
      SharedPreferences.getInstance().then((p) => p.setInt('unlocked', n));
    }
  }

  void _story(List<StoryBeat> b, VoidCallback next) {
    if (b.isEmpty) {
      next();
    } else {
      setState(() { beats = b; afterStory = next; scr = Scr.story; });
    }
  }

  void _play(int i) => setState(() { level = i; attempt++; game = LalBirGame(levelIndex: i); scr = Scr.game; });
  void _start(int i, {bool intro = false}) => _story([if (intro) ...StoryData.intro, ...StoryData.pre(i)], () => _play(i));
  void _menu() => setState(() { game = null; scr = Scr.menu; });

  void _next() {
    _unlock(level + 2);
    _story(StoryData.post(level), () {
      if (level + 1 < Levels.all.length) {
        _start(level + 1);
      } else {
        _story(StoryData.ending, _menu);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    switch (scr) {
      case Scr.menu:
        return Scaffold(body: MainMenu(onStart: () => _start(0, intro: true), onLevels: () => setState(() => scr = Scr.levels)));
      case Scr.levels:
        return Scaffold(body: LevelSelect(unlocked: unlocked, onPick: _start, onBack: _menu));
      case Scr.story:
        return Scaffold(body: StoryScreen(key: ValueKey(beats), beats: beats, onDone: () => afterStory?.call()));
      case Scr.game:
        final g = game!;
        return Scaffold(
          body: Focus(
            autofocus: true,
            onKeyEvent: (node, e) { // keyboard support for desktop/emulator testing
              final k = e.logicalKey, down = e is! KeyUpEvent;
              if (k == LogicalKeyboardKey.arrowLeft || k == LogicalKeyboardKey.keyA) g.input.left = down;
              if (k == LogicalKeyboardKey.arrowRight || k == LogicalKeyboardKey.keyD) g.input.right = down;
              if (e is KeyDownEvent && (k == LogicalKeyboardKey.arrowUp || k == LogicalKeyboardKey.keyW || k == LogicalKeyboardKey.space)) g.input.jump();
              if (e is KeyDownEvent && k == LogicalKeyboardKey.keyR) _play(level);
              return KeyEventResult.handled;
            },
            child: GameWidget<LalBirGame>(
              key: ValueKey('game$level-$attempt'),
              game: g,
              initialActiveOverlays: const ['hud'],
              overlayBuilderMap: {
                'hud': (_, gm) => Hud(game: gm, onMenu: _menu, onRestart: () => _play(level)),
                'win': (_, gm) => ResultPanel(game: gm, win: true, onNext: _next, onRetry: () => _play(level), onMenu: _menu),
                'over': (_, gm) => ResultPanel(game: gm, win: false, onNext: _next, onRetry: () => _play(level), onMenu: _menu),
              },
            ),
          ),
        );
    }
  }
}
