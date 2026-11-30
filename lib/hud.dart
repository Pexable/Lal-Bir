import 'package:flutter/material.dart';
import '../data/levels.dart';
import '../game/lal_bir_game.dart';
import '../game/sfx.dart';

class _PadBtn extends StatelessWidget {
  const _PadBtn(this.label, this.down, this.up);
  final String label;
  final VoidCallback down, up;
  @override
  Widget build(BuildContext context) => Listener(
        onPointerDown: (_) => down(),
        onPointerUp: (_) => up(),
        onPointerCancel: (_) => up(),
        child: Container(
          width: 84,
          height: 84,
          alignment: Alignment.center,
          decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withOpacity(.2), border: Border.all(color: Colors.white54, width: 3)),
          child: Text(label, style: const TextStyle(fontSize: 32, color: Colors.white70)),
        ),
      );
}

/// HUD: hearts, level, stars, key, boss bar, restart/mute/menu + semi-transparent touch controls.
class Hud extends StatefulWidget {
  const Hud({super.key, required this.game, required this.onMenu, required this.onRestart});
  final LalBirGame game;
  final VoidCallback onMenu, onRestart;
  @override
  State<Hud> createState() => _HudState();
}

class _HudState extends State<Hud> {
  @override
  Widget build(BuildContext context) {
    final g = widget.game;
    Widget chip(Widget w) => Padding(padding: const EdgeInsets.only(right: 14), child: w);
    const ts = TextStyle(fontWeight: FontWeight.bold, fontSize: 17, shadows: [Shadow(blurRadius: 3)]);
    return SafeArea(
      child: Stack(children: [
        Positioned(
          top: 4,
          left: 8,
          right: 8,
          child: Row(children: [
            chip(ValueListenableBuilder<int>(
                valueListenable: g.lives,
                builder: (_, v, __) => Text('${'♥' * v}${'♡' * (3 - v).clamp(0, 3)}', style: ts.copyWith(color: const Color(0xFFFF4D4D), fontSize: 22)))),
            chip(Text('লেভেল ${bn(g.levelIndex + 1)}', style: ts)),
            chip(ValueListenableBuilder<int>(
                valueListenable: g.stars, builder: (_, v, __) => Text('★ ${bn(v)}/${bn(g.totalStars)}', style: ts.copyWith(color: const Color(0xFFFFD23F))))),
            if (g.def.keys.isNotEmpty)
              ValueListenableBuilder<bool>(valueListenable: g.hasKey, builder: (_, v, __) => Text(v ? '🗝️✔' : '🗝️✗', style: ts)),
            const Spacer(),
            IconButton(tooltip: 'রিস্টার্ট', onPressed: widget.onRestart, icon: const Icon(Icons.refresh)),
            IconButton(
                tooltip: 'শব্দ',
                onPressed: () => setState(() => Sfx.muted = !Sfx.muted),
                icon: Icon(Sfx.muted ? Icons.volume_off : Icons.volume_up)),
            IconButton(tooltip: 'মেনু', onPressed: widget.onMenu, icon: const Icon(Icons.menu)),
          ]),
        ),
        if (g.def.boss)
          Positioned(
            top: 44,
            left: 0,
            right: 0,
            child: Center(
              child: ValueListenableBuilder<int>(
                valueListenable: g.bossHp,
                builder: (_, v, __) => v <= 0
                    ? const SizedBox()
                    : SizedBox(width: 260, child: LinearProgressIndicator(value: v / 5, minHeight: 12, color: Colors.redAccent, backgroundColor: Colors.black54)),
              ),
            ),
          ),
        Positioned(
          left: 16,
          bottom: 12,
          child: Row(children: [
            _PadBtn('◀', () => g.input.left = true, () => g.input.left = false),
            const SizedBox(width: 16),
            _PadBtn('▶', () => g.input.right = true, () => g.input.right = false),
          ]),
        ),
        Positioned(right: 20, bottom: 12, child: _PadBtn('▲', g.input.jump, () {})),
      ]),
    );
  }
}

/// Victory / Game Over panel.
class ResultPanel extends StatelessWidget {
  const ResultPanel({super.key, required this.game, required this.win, required this.onNext, required this.onRetry, required this.onMenu});
  final LalBirGame game;
  final bool win;
  final VoidCallback onNext, onRetry, onMenu;
  @override
  Widget build(BuildContext context) {
    final style = FilledButton.styleFrom(backgroundColor: const Color(0xFFD62828), minimumSize: const Size(200, 44));
    return Container(
      color: Colors.black54,
      child: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(win ? 'লেভেল সম্পন্ন! 🎉' : 'খেলা শেষ 💔', style: const TextStyle(fontSize: 38, fontWeight: FontWeight.w900)),
          if (win) Text('★ ${bn(game.stars.value)} / ${bn(game.totalStars)} তারা', style: const TextStyle(fontSize: 24, color: Color(0xFFFFD23F))),
          const SizedBox(height: 12),
          Wrap(spacing: 10, runSpacing: 10, alignment: WrapAlignment.center, children: [
            if (win) FilledButton(style: style, onPressed: onNext, child: const Text('পরবর্তী ▶')),
            FilledButton(style: style, onPressed: onRetry, child: Text(win ? 'আবার খেলুন' : 'আবার চেষ্টা')),
            FilledButton(style: style, onPressed: onMenu, child: const Text('মেনু')),
          ]),
        ]),
      ),
    );
  }
}
