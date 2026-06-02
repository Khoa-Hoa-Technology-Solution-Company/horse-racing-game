import 'dart:math';
import 'dart:typed_data';
import 'package:audioplayers/audioplayers.dart';

class SoundService {
  static final SoundService _instance = SoundService._();
  factory SoundService() => _instance;
  SoundService._();

  final AudioPlayer _sfxPlayer = AudioPlayer();
  final AudioPlayer _hoofPlayer = AudioPlayer();

  final Map<String, Uint8List> _soundCache = {};
  bool _initialized = false;
  bool _sfxEnabled = true;
  int _lastHoofTime = 0;

  bool get sfxEnabled => _sfxEnabled;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    await _sfxPlayer.setReleaseMode(ReleaseMode.release);
    await _hoofPlayer.setReleaseMode(ReleaseMode.stop);
    _generateSounds();
  }

  void _generateSounds() {
    _soundCache['click'] = _makeClick();
    _soundCache['countdown'] = _makeCountdown();
    _soundCache['race_start'] = _makeRaceStart();
    _soundCache['win'] = _makeWin();
    _soundCache['lose'] = _makeLose();
    _soundCache['hoof'] = _makeHoofbeat();
    _soundCache['bet'] = _makeBet();
    _soundCache['coin'] = _makeCoin();
  }

  Uint8List _makeClick() {
    return _encodeWav(_makeToneWithHarmonics(900, 0.06, 0.5, [1.0, 0.3, 0.15]));
  }

  Uint8List _makeCountdown() {
    return _encodeWav(_concat([
      _makeToneWithHarmonics(880, 0.12, 0.7, [1.0, 0.5, 0.2]),
      _makeTone(440, 0.05, 0.4),
    ]));
  }

  Uint8List _makeRaceStart() {
    return _encodeWav(_concat([
      _makeToneWithHarmonics(523, 0.1, 0.6, [1.0, 0.5, 0.2]),
      _makeToneWithHarmonics(659, 0.1, 0.6, [1.0, 0.5, 0.2]),
      _makeToneWithHarmonics(784, 0.1, 0.6, [1.0, 0.5, 0.2]),
      _makeToneWithHarmonics(1047, 0.4, 0.8, [1.0, 0.6, 0.3, 0.1]),
    ]));
  }

  Uint8List _makeWin() {
    final scale = [523.0, 587, 659.0, 698.0, 784.0, 880.0, 988.0, 1047.0, 1175.0, 1319.0];
    final parts = <Float32List>[];
    for (int i = 0; i < scale.length; i++) {
      final dur = i < scale.length - 1 ? 0.14 : 0.4;
      parts.add(_makeToneWithHarmonics(scale[i].toDouble(), dur, 0.5, [1.0, 0.4, 0.15]));
    }
    return _encodeWav(_concat(parts));
  }

  Uint8List _makeLose() {
    return _encodeWav(_concat([
      _makeToneWithHarmonics(392, 0.25, 0.5, [1.0, 0.3]),
      _makeToneWithHarmonics(330, 0.2, 0.45, [1.0, 0.3]),
      _makeToneWithHarmonics(262, 0.4, 0.4, [1.0, 0.2]),
    ]));
  }

  Uint8List _makeHoofbeat() {
    return _encodeWav(_concat([
      _makeTone(60, 0.05, 0.8),
      _makeNoise(0.05, 0.4),
      _makeTone(80, 0.03, 0.5),
      _makeNoise(0.03, 0.3),
    ]));
  }

  Uint8List _makeBet() {
    return _encodeWav(_concat([
      _makeToneWithHarmonics(523, 0.08, 0.5, [1.0, 0.4]),
      _makeToneWithHarmonics(659, 0.08, 0.5, [1.0, 0.4]),
      _makeToneWithHarmonics(784, 0.12, 0.6, [1.0, 0.4]),
    ]));
  }

  Uint8List _makeCoin() {
    return _encodeWav(_concat([
      _makeToneWithHarmonics(1200, 0.06, 0.6, [1.0, 0.3, 0.1]),
      _makeToneWithHarmonics(1600, 0.08, 0.5, [1.0, 0.2]),
      _makeToneWithHarmonics(2400, 0.18, 0.3, [1.0, 0.1]),
    ]));
  }

  Uint8List _encodeWav(Float32List samples) {
    const sr = 44100;
    const nc = 1;
    const bps = 16;
    final dataSize = samples.length * nc * bps ~/ 8;
    final fileSize = 36 + dataSize;
    final bytes = Uint8List(44 + dataSize);
    final bd = ByteData.view(bytes.buffer);

    void ws(int o, String s) { for (int i = 0; i < s.length; i++) bytes[o + i] = s.codeUnitAt(i); }
    ws(0, 'RIFF'); bd.setUint32(4, fileSize, Endian.little);
    ws(8, 'WAVE'); ws(12, 'fmt ');
    bd.setUint32(16, 16, Endian.little); bd.setUint16(20, 1, Endian.little);
    bd.setUint16(22, nc, Endian.little); bd.setUint32(24, sr, Endian.little);
    bd.setUint32(28, sr * nc * bps ~/ 8, Endian.little);
    bd.setUint16(32, nc * bps ~/ 8, Endian.little); bd.setUint16(34, bps, Endian.little);
    ws(36, 'data'); bd.setUint32(40, dataSize, Endian.little);
    for (int i = 0; i < samples.length; i++) {
      final s = (samples[i].clamp(-1.0, 1.0) * 32767).round().clamp(-32768, 32767);
      bd.setInt16(44 + i * 2, s, Endian.little);
    }
    return bytes;
  }

  Float32List _makeToneWithHarmonics(double freq, double duration, double vol, List<double> harmonics) {
    const sr = 44100;
    final n = (sr * duration).round();
    final s = Float32List(n);
    for (int i = 0; i < n; i++) {
      final t = i / sr;
      final env = _envelope(i, n);
      double wave = 0;
      for (int h = 0; h < harmonics.length; h++) {
        wave += harmonics[h] * sin(2 * pi * freq * (h + 1) * t);
      }
      s[i] = (wave / harmonics.length * vol * env).clamp(-1.0, 1.0);
    }
    return s;
  }

  Float32List _makeTone(double freq, double duration, double vol) {
    const sr = 44100;
    final n = (sr * duration).round();
    final s = Float32List(n);
    for (int i = 0; i < n; i++) {
      final t = i / sr;
      final env = _envelope(i, n);
      s[i] = (sin(2 * pi * freq * t) * vol * env).clamp(-1.0, 1.0);
    }
    return s;
  }

  Float32List _makeNoise(double duration, double vol) {
    const sr = 44100;
    final n = (sr * duration).round();
    final rng = Random(42);
    final s = Float32List(n);
    for (int i = 0; i < n; i++) {
      final env = _envelope(i, n);
      s[i] = ((rng.nextDouble() * 2 - 1) * vol * env).clamp(-1.0, 1.0);
    }
    return s;
  }

  double _envelope(int i, int n) {
    final p = i / n;
    if (p < 0.005) return p / 0.005;
    if (p > 0.75) return (1.0 - p) / 0.25;
    return 1.0;
  }

  Float32List _concat(List<Float32List> arr) {
    final total = arr.fold<int>(0, (s, w) => s + w.length);
    final out = Float32List(total);
    int off = 0;
    for (final w in arr) {
      out.setRange(off, off + w.length, w);
      off += w.length;
    }
    return out;
  }

  Future<void> _playSfx(String name) async {
    if (!_sfxEnabled) return;
    final bytes = _soundCache[name];
    if (bytes == null) return;
    try {
      await _sfxPlayer.stop();
      await _sfxPlayer.play(BytesSource(bytes));
    } catch (_) {}
  }

  Future<void> _playHoof() async {
    if (!_sfxEnabled) return;
    final bytes = _soundCache['hoof'];
    if (bytes == null) return;
    try {
      await _hoofPlayer.stop();
      await _hoofPlayer.play(BytesSource(bytes));
    } catch (_) {}
  }

  Future<void> playClick() async { await _playSfx('click'); }
  Future<void> playBet() async { await _playSfx('bet'); }
  Future<void> playCountdown() async { await _playSfx('countdown'); }
  Future<void> playRaceStart() async { await _playSfx('race_start'); }
  Future<void> playWin() async { await _playSfx('win'); }
  Future<void> playLose() async { await _playSfx('lose'); }
  Future<void> playCoin() async { await _playSfx('coin'); }

  void playHoofbeat() {
    if (!_sfxEnabled) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - _lastHoofTime < 120) return;
    _lastHoofTime = now;
    _playHoof();
  }

  void setSfxEnabled(bool v) { _sfxEnabled = v; }

  Future<void> dispose() async {
    await _sfxPlayer.dispose();
    await _hoofPlayer.dispose();
  }
}
