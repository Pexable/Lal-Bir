import 'dart:math';
import 'dart:typed_data';
import 'package:audioplayers/audioplayers.dart';

/// Procedural retro sound effects: WAV bytes are synthesized in Dart (no asset files).
class Sfx {
  static bool muted = false;
  static int _active = 0;
  static final _rnd = Random(1);
  static final Map<String, Uint8List> _cache = {};

  // name -> [wave (0 square, 1 sine, 2 noise), volume, then triples: freqStart, freqEnd, seconds ...]
  static const _defs = <String, List<double>>{
    'jump': [0, .25, 300, 700, .15],
    'flutter': [2, .10, 0, 0, .14],
    'star': [1, .35, 900, 1300, .09, 1300, 1800, .12],
    'key': [0, .22, 600, 600, .08, 900, 900, .08, 1200, 1200, .16],
    'squash': [0, .3, 320, 70, .2],
    'hurt': [0, .3, 220, 80, .28],
    'boom': [2, .5, 0, 0, .6],
    'win': [1, .4, 523, 523, .12, 659, 659, .12, 784, 784, .12, 1046, 1046, .35],
    'roll': [2, .06, 0, 0, .05],
    'splash': [2, .3, 0, 0, .3],
  };

  static Uint8List _build(List<double> d) {
    const sr = 22050;
    final s = <int>[];
    final wave = d[0].toInt();
    final vol = d[1];
    for (var i = 2; i + 2 < d.length; i += 3) {
      final n = (d[i + 2] * sr).toInt();
      var ph = 0.0;
      for (var k = 0; k < n; k++) {
        final t = k / n;
        ph += 2 * pi * (d[i] + (d[i + 1] - d[i]) * t) / sr;
        final v = wave == 0 ? (sin(ph) >= 0 ? 1.0 : -1.0) : wave == 1 ? sin(ph) : _rnd.nextDouble() * 2 - 1;
        s.add((v * pow(1 - t, 1.5) * vol * 32767).toInt());
      }
    }
    final b = ByteData(44 + s.length * 2);
    void str(int o, String x) {
      for (var i = 0; i < 4; i++) {
        b.setUint8(o + i, x.codeUnitAt(i));
      }
    }
    str(0, 'RIFF');
    b.setUint32(4, 36 + s.length * 2, Endian.little);
    str(8, 'WAVE');
    str(12, 'fmt ');
    b.setUint32(16, 16, Endian.little);
    b.setUint16(20, 1, Endian.little);
    b.setUint16(22, 1, Endian.little);
    b.setUint32(24, sr, Endian.little);
    b.setUint32(28, sr * 2, Endian.little);
    b.setUint16(32, 2, Endian.little);
    b.setUint16(34, 16, Endian.little);
    str(36, 'data');
    b.setUint32(40, s.length * 2, Endian.little);
    for (var i = 0; i < s.length; i++) {
      b.setInt16(44 + i * 2, s[i], Endian.little);
    }
    return b.buffer.asUint8List();
  }

  static Future<void> play(String name) async {
    final d = _defs[name];
    if (muted || d == null || _active > 5) return;
    _active++;
    try {
      final p = AudioPlayer();
      await p.play(BytesSource(_cache.putIfAbsent(name, () => _build(d))));
      Future.delayed(const Duration(milliseconds: 1500), () {
        _active--;
        p.dispose();
      });
    } catch (_) {
      _active--;
    }
  }
}
