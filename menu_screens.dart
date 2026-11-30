import 'package:flutter/material.dart';
import '../data/levels.dart';
import '../data/story_data.dart';
import '../game/sfx.dart';

const _bg = BoxDecoration(
    gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF1E3C72), Color(0xFF0A1230)]));

ButtonStyle _bigBtn() => FilledButton.styleFrom(
    backgroundColor: const Color(0xFFD62828), minimumSize: const Size(240, 46), textStyle: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold));

class _Logo extends StatelessWidget {
  const _Logo();
  @override
  Widget build(BuildContext context) => CustomPaint(size: const Size(64, 64), painter: _LogoPainter());
}

class _LogoPainter extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    final ctr = s.center(Offset.zero), r = s.width / 2;
    c.drawCircle(ctr, r, Paint()..color = const Color(0xFFD40000));
    c.drawArc(Rect.fromCircle(center: ctr, radius: r * .86), -2.8, 2.5, false,
        Paint()..color = const Color(0xFF2E9E3A)..style = PaintingStyle.stroke..strokeWidth = r * .28);
    for (final dx in [-.3, .3]) {
      c.drawOval(Rect.fromCenter(center: ctr + Offset(dx * r, 0), width: r * .3, height: r * .38), Paint()..color = Colors.white);
      c.drawCircle(ctr + Offset(dx * r + 2, 1), r * .08, Paint()..color = Colors.black);
    }
  }
  @override
  bool shouldRepaint(_) => false;
}

class MainMenu extends StatefulWidget {
  const MainMenu({super.key, required this.onStart, required this.onLevels});
  final VoidCallback onStart, onLevels;
  @override
  State<MainMenu> createState() => _MainMenuState();
}

class _MainMenuState extends State<MainMenu> {
  @override
  Widget build(BuildContext context) => Container(
        decoration: _bg,
        child: Center(
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const _Logo(),
              const Text('লাল বীর', style: TextStyle(fontSize: 52, fontWeight: FontWeight.w900, color: Color(0xFFFF4040), height: 1.1)),
              const Text('Lal Bir', style: TextStyle(color: Colors.white70)),
              const SizedBox(height: 10),
              Wrap(spacing: 12, runSpacing: 10, alignment: WrapAlignment.center, children: [
                FilledButton(style: _bigBtn(), onPressed: widget.onStart, child: const Text('খেলা শুরু')),
                FilledButton(style: _bigBtn(), onPressed: widget.onLevels, child: const Text('লেভেল নির্বাচন')),
                FilledButton(style: _bigBtn(), onPressed: () => showAbout(context), child: const Text('পরিচিতি / About')),
                FilledButton(
                    style: _bigBtn(),
                    onPressed: () => setState(() => Sfx.muted = !Sfx.muted),
                    child: Text(Sfx.muted ? '🔇 শব্দ বন্ধ' : '🔊 শব্দ চালু')),
              ]),
            ]),
          ),
        ),
      );
}

class LevelSelect extends StatelessWidget {
  const LevelSelect({super.key, required this.unlocked, required this.onPick, required this.onBack});
  final int unlocked;
  final void Function(int) onPick;
  final VoidCallback onBack;
  @override
  Widget build(BuildContext context) => Container(
        decoration: _bg,
        child: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('লেভেল নির্বাচন', style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold)),
            const SizedBox(height: 14),
            Wrap(spacing: 12, runSpacing: 12, children: [
              for (var i = 0; i < Levels.all.length; i++)
                SizedBox(
                  width: 110,
                  height: 80,
                  child: OutlinedButton(
                    onPressed: i < unlocked ? () => onPick(i) : null,
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Text(bn(i + 1), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
                      Text(i < unlocked ? Levels.all[i].name : '🔒', style: const TextStyle(fontSize: 12)),
                    ]),
                  ),
                ),
            ]),
            const SizedBox(height: 16),
            FilledButton(style: _bigBtn(), onPressed: onBack, child: const Text('← ফিরে যান')),
          ]),
        ),
      );
}

/// Dialogue popup sequence driven by StoryData beats.
class StoryScreen extends StatefulWidget {
  const StoryScreen({super.key, required this.beats, required this.onDone});
  final List<StoryBeat> beats;
  final VoidCallback onDone;
  @override
  State<StoryScreen> createState() => _StoryScreenState();
}

class _StoryScreenState extends State<StoryScreen> {
  int i = 0;
  void _next() => i + 1 < widget.beats.length ? setState(() => i++) : widget.onDone();
  @override
  Widget build(BuildContext context) {
    final b = widget.beats[i];
    return GestureDetector(
      onTap: _next,
      child: Container(
        decoration: _bg,
        alignment: Alignment.bottomCenter,
        padding: const EdgeInsets.all(20),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 640),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white54, width: 2)),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(b.speaker, style: const TextStyle(color: Color(0xFF7CE08A), fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 6),
            Text(b.text, style: const TextStyle(fontSize: 20, height: 1.4)),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(onPressed: _next, child: Text(i + 1 < widget.beats.length ? 'পরবর্তী ▶' : 'শুরু ▶')),
            ),
          ]),
        ),
      ),
    );
  }
}

void showAbout(BuildContext context) {
  Widget row(String k, String v) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(k, style: const TextStyle(color: Color(0xFF7CE08A), fontWeight: FontWeight.bold)),
          Text(v, style: const TextStyle(fontSize: 15, height: 1.3)),
        ]),
      );
  showDialog(
    context: context,
    builder: (_) => AlertDialog(
      backgroundColor: const Color(0xFF14204A),
      title: const Row(children: [_Logo(), SizedBox(width: 12), Expanded(child: Text('পরিচিতি / About'))]),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            row('ডেভেলপার ও নির্মাতা / Developer & Creator',
                'S M Fahim Habib Mobassir\nসরদার মোহাম্মদ ফাহিম হাবিব মোবাশশির'),
            row('প্রতিষ্ঠান / Brand', 'My Gadget (মাই গ্যাজেট)\nConsumer Electronics & Robotics'),
            row('অবস্থান / Location', 'Satkhira, Bangladesh (সাতক্ষীরা, বাংলাদেশ)'),
            const Divider(),
            const Text('এই ইন্ডি ফিজিক্স গেমটি অনেক ভালোবাসা ও আবেগ দিয়ে তৈরি।\n'
                'This indie physics game was built with passion — thank you for playing!',
                style: TextStyle(fontStyle: FontStyle.italic, height: 1.4)),
          ]),
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('বন্ধ করুন / Close'))],
    ),
  );
}
