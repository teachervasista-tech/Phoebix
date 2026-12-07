// The recording kit for the video tour (tour.dart): a stage around the app with a mouse pointer, captions and
// title cards, and a recorder that saves every changed frame as a PNG with how many frames it is held for.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phoebix/ui/theme.dart';

const fps = 30;
const _tick = Duration(microseconds: 1000000 ~/ fps);

/// The video is 1920 x 1080, drawn at 1.2 times: the app gets the top 1600 x 800 (near its own 1320 x 820
/// window), and the captions a band of their own below it, so they never cover the screen being shown.
const videoSize = Size(1920, 1080);
const scale = 1.2;
const appSize = Size(1600, 800);
const _band = 100.0;

/// Loads the Windows fonts the app asks for, so the frames look as on a shop's PC.
Future<void> loadFonts() async {
  Future<void> family(String name, List<String> files) async {
    final loader = FontLoader(name);
    for (final f in files) {
      loader.addFont(Future.value(ByteData.sublistView(File(f).readAsBytesSync())));
    }
    await loader.load();
  }

  const fonts = r'C:\Windows\Fonts\';
  await family('Segoe UI', [for (final f in ['segoeui', 'seguisb', 'segoeuib', 'segoeuil']) '$fonts$f.ttf']);
  await family('Consolas', ['${fonts}consola.ttf']);
  final flutterRoot = Platform.environment['FLUTTER_ROOT'] ?? r'C:\Users\vince\flutter';
  await family('MaterialIcons', ['$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf']);
}

class Studio {
  Studio(this.tester, this.out);

  final WidgetTester tester;
  final Directory out;

  final _stage = GlobalKey();
  final pointer = ValueNotifier<Offset>(const Offset(900, 560));
  final pressed = ValueNotifier<bool>(false);
  final caption = ValueNotifier<(String, String)?>(null);
  final card = ValueNotifier<(String, String)?>(null);
  final contact = ValueNotifier<bool>(false);

  TestGesture? _mouse;
  Uint8List? _last;
  int _frames = 0;
  final _list = StringBuffer();
  final chapters = <(Duration, String)>[];
  int _saved = 0;
  ui.Image? logo;
  ui.Image? vasista;
  String? _lastName;

  /// Keeps a copy of the picture on screen now as snap-[name].png (for checking the tour, not for the video).
  void snap(String name) => File('${out.path}/$_lastName').copySync('${out.path}/snap-$name.png');

  /// What the tour is doing, written to the file named by PHOEBIX_VIDEO_TRACE, to find a step that fails or
  /// hangs.
  void log(String what) => _t('[${time.inSeconds}s] ${what.split('\n').first}');

  static void _t(String line) {
    final f = Platform.environment['PHOEBIX_VIDEO_TRACE'];
    if (f != null) File(f).writeAsStringSync('$line\n', mode: FileMode.append, flush: true);
  }

  Duration get time => Duration(microseconds: _frames * 1000000 ~/ fps);

  /// The app above the caption band, with the title card and the pointer drawn over both.
  Widget stage(Widget app) => RepaintBoundary(
        key: _stage,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Stack(fit: StackFit.expand, children: [
            Column(children: [
              SizedBox.fromSize(
                size: appSize,
                child: Builder(builder: (context) => MediaQuery(
                    data: MediaQuery.of(context).copyWith(size: appSize), child: app)),
              ),
              SizedBox(
                height: _band,
                child: ValueListenableBuilder(valueListenable: caption, builder: (context, c, _) => _Caption(c)),
              ),
            ]),
            IgnorePointer(child: _Overlay(this)),
          ]),
        ),
      );

  Future<void> start() async {
    tester.view.physicalSize = videoSize;
    tester.view.devicePixelRatio = scale;
    if (out.existsSync()) out.deleteSync(recursive: true);
    out.createSync(recursive: true);
    Future<ui.Image?> image(String path, int width) => tester.runAsync(() async {
          final codec = await ui.instantiateImageCodec(File(path).readAsBytesSync(), targetWidth: width);
          return (await codec.getNextFrame()).image;
        });
    logo = await image('assets/brand/phoebix.png', 220);
    vasista = await image('tool/video/vasista.png', 780);
  }

  Future<void> _mouseReady() async {
    if (_mouse != null) return;
    _mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await _mouse!.addPointer(location: pointer.value);
  }

  /// One video frame: let the app's real futures run, move the clock a frame on, and save the picture if it
  /// changed (an unchanged one is held a frame longer).
  Future<void> frame() async {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 1)));
    await tester.binding.delayed(_tick);
    // Nothing to redraw (no animation, timer or change asked for a frame): the last picture is held, which saves
    // taking a picture at all, the slow part.
    final changed = tester.binding.hasScheduledFrame || _last == null;
    await tester.pump();
    final boundary = _stage.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final picture = !changed ? null : await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: scale);
      final raw = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!.buffer.asUint8List();
      if (_last != null && _same(raw, _last!)) {
        image.dispose();
        return null;
      }
      final png = (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
      image.dispose();
      _last = raw;
      return png;
    });
    if (picture != null) {
      _saved++;
      final name = 'f${_saved.toString().padLeft(5, '0')}.png';
      File('${out.path}/$name').writeAsBytesSync(picture);
      _lastName = name;
      _list.write('\n$name ');
    }
    _list.write('+');
    _frames++;
  }

  static bool _same(Uint8List a, Uint8List b) {
    if (a.length != b.length) return false;
    final x = a.buffer.asUint64List(a.offsetInBytes, a.length ~/ 8);
    final y = b.buffer.asUint64List(b.offsetInBytes, b.length ~/ 8);
    for (var i = 0; i < x.length; i++) {
      if (x[i] != y[i]) return false;
    }
    return true;
  }

  Future<void> wait(double seconds) async {
    for (var i = 0; i < (seconds * fps).round(); i++) {
      await frame();
    }
  }

  /// [f] inside the app only, so a caption that repeats a button's words is never clicked.
  static Finder inApp(Finder f) => find.descendant(of: find.byType(MaterialApp), matching: f);

  /// Glides the pointer to [target] (a finder's centre, or a point) with the real mouse, so hovers show.
  Future<void> moveTo(Object target, {double seconds = 0.6, Offset nudge = Offset.zero}) async {
    log('move to $target');
    await _mouseReady();
    final to = (target is Offset ? target : tester.getCenter(inApp(target as Finder).first)) + nudge;
    // (inApp is applied here only: wrapping a finder twice makes it very slow to search.)
    final from = pointer.value;
    final steps = math.max(1, (seconds * fps).round());
    for (var i = 1; i <= steps; i++) {
      final t = Curves.easeInOutCubic.transform(i / steps);
      pointer.value = Offset.lerp(from, to, t)!;
      await _mouse!.moveTo(pointer.value);
      await frame();
    }
  }

  /// Moves to [target] and clicks it.
  Future<void> click(Object target, {double after = 0.5, Offset nudge = Offset.zero}) async {
    await moveTo(target, nudge: nudge);
    await wait(0.12);
    pressed.value = true;
    await _mouse!.down(pointer.value);
    await frame();
    await frame();
    await _mouse!.up();
    await frame();
    pressed.value = false;
    await wait(after);
  }

  /// Types [text] into [field] a few letters at a time, as a person would.
  /// Types [text] into [field] (replacing what it holds) a few letters at a time, as a person would.
  Future<void> type(Finder field, String text, {double after = 0.4, bool clickFirst = true}) async {
    log('type "$text"');
    if (clickFirst) await click(field, after: 0.15);
    // Found once: a finder nested in finders is slow to search again on every letter.
    final element = inApp(field).evaluate().first;
    final target = find.byElementPredicate((e) => identical(e, element));
    for (var i = 1; i <= text.length; i++) {
      await tester.enterText(target, text.substring(0, i));
      await frame();
      await frame();
      if (text[i - 1] == ' ') await frame();
    }
    await wait(after);
  }

  Future<void> key(LogicalKeyboardKey key, {double after = 0.5}) async {
    await tester.sendKeyEvent(key);
    await wait(after);
  }

  Future<void> enter({double after = 0.6}) async {
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await wait(after);
  }

  /// Scrolls the scrollable under the pointer by [dy] logical pixels, smoothly, with the mouse wheel.
  Future<void> scroll(double dy, {double seconds = 0.8}) async {
    await _mouseReady();
    final steps = math.max(1, (seconds * fps).round());
    for (var i = 0; i < steps; i++) {
      await tester.sendEventToBinding(PointerScrollEvent(position: pointer.value, scrollDelta: Offset(0, dy / steps)));
      await frame();
    }
  }

  /// Shows a caption at the bottom of the screen; a new chapter also goes into the YouTube description.
  Future<void> say(String title, String body, {double hold = 0, bool chapter = false}) async {
    log('say $title');
    if (chapter) chapters.add((time, title));
    caption.value = (title, body);
    await wait(hold);
  }

  Future<void> quiet() async {
    caption.value = null;
    await wait(0.3);
  }

  /// A full-screen title card over the app.
  Future<void> titleCard(String title, String body, {double hold = 3, String? chapter}) async {
    if (chapter != null) chapters.add((time, chapter));
    caption.value = null;
    card.value = (title, body);
    await wait(hold);
    card.value = null;
    await wait(0.5);
  }

  /// The closing card: Vasista Technologies, to contact for a demo or to buy. It stays up to the end of the
  /// video, long enough for YouTube's end screen.
  Future<void> contactCard({double hold = 12}) async {
    chapters.add((time, 'Contact for a demo or to buy'));
    caption.value = null;
    pointer.value = const Offset(-50, -50);
    contact.value = true;
    await wait(hold);
  }

  /// Writes the frame list (each saved PNG and how many frames it is held) and the chapters.
  void finish() {
    File('${out.path}/frames.txt').writeAsStringSync('$fps${_list.toString()}\n');
    String stamp(Duration d) => '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';
    // YouTube shows chapters only when each is at least 10 seconds long: a shorter one is joined to the next,
    // and a short last one to the one before.
    const shortest = Duration(seconds: 10);
    final joined = <(Duration, String)>[];
    for (var i = 0; i < chapters.length; i++) {
      var (start, title) = chapters[i];
      while (i + 1 < chapters.length && chapters[i + 1].$1 - start < shortest) {
        title = '$title & ${chapters[++i].$2}';
      }
      joined.add((start, title));
    }
    if (joined.length > 1 && time - joined.last.$1 < shortest) joined.removeLast();
    File('${out.path}/chapters.txt').writeAsStringSync([for (final c in joined) '${stamp(c.$1)} ${c.$2}'].join('\n'));
  }
}

class _Overlay extends StatelessWidget {
  const _Overlay(this.studio);

  final Studio studio;

  static const _font = 'Segoe UI';

  @override
  Widget build(BuildContext context) => Stack(fit: StackFit.expand, children: [
        ValueListenableBuilder(
          valueListenable: studio.card,
          builder: (context, card, _) => AnimatedOpacity(
            opacity: card == null ? 0 : 1,
            duration: const Duration(milliseconds: 450),
            child: card == null ? const SizedBox.shrink() : _Card(card, studio.logo),
          ),
        ),
        ValueListenableBuilder(
          valueListenable: studio.contact,
          builder: (context, on, _) => AnimatedOpacity(
            opacity: on ? 1 : 0,
            duration: const Duration(milliseconds: 600),
            child: on ? _Contact(studio.vasista) : const SizedBox.shrink(),
          ),
        ),
        ValueListenableBuilder(
          valueListenable: studio.pointer,
          builder: (context, at, _) => ValueListenableBuilder(
            valueListenable: studio.pressed,
            builder: (context, down, _) => CustomPaint(painter: _Pointer(at, down)),
          ),
        ),
      ]);
}

/// The caption band under the app: a green mark, a title and one line about what is on screen.
class _Caption extends StatelessWidget {
  const _Caption(this.caption);

  final (String, String)? caption;

  @override
  Widget build(BuildContext context) => Container(
        color: const Color(0xFF16212B),
        padding: const EdgeInsets.symmetric(horizontal: 40),
        alignment: Alignment.centerLeft,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 350),
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween(begin: const Offset(0, 0.25), end: Offset.zero)
                  .animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)),
              child: child,
            ),
          ),
          layoutBuilder: (current, previous) =>
              Stack(alignment: Alignment.centerLeft, children: [...previous, ?current]),
          child: caption == null ? _brand() : _line(caption!),
        ),
      );

  static const _font = _Overlay._font;

  Widget _brand() => const Row(key: ValueKey('brand'), children: [
        Text('Phoebix', style: TextStyle(fontFamily: _font, fontSize: 22, fontWeight: FontWeight.w700,
            color: Color(0xFF3FB38F))),
        SizedBox(width: 14),
        Text('Pharmacy billing, stock and GST', style: TextStyle(fontFamily: _font, fontSize: 18,
            color: Color(0xFF9FB0BD))),
      ]);

  Widget _line((String, String) c) => Row(key: ValueKey(c), children: [
        Container(width: 6, height: 56, decoration: BoxDecoration(color: const Color(0xFF3FB38F),
            borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 20),
        Expanded(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(c.$1, style: const TextStyle(fontFamily: _font, fontSize: 23, fontWeight: FontWeight.w700,
                color: Colors.white)),
            if (c.$2.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(c.$2, style: const TextStyle(fontFamily: _font, fontSize: 18, color: Color(0xFFD5DEE5))),
            ],
          ]),
        ),
      ]);
}

class _Card extends StatelessWidget {
  const _Card(this.card, this.logo);

  final (String, String) card;
  final ui.Image? logo;

  @override
  Widget build(BuildContext context) => Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
              colors: [Color(0xFF1E5E50), Palette.green, Color(0xFF2F8C76)]),
        ),
        child: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: RawImage(image: logo, width: 110, height: 110),
            ),
            const SizedBox(height: 26),
            Text(card.$1, textAlign: TextAlign.center, style: const TextStyle(fontFamily: _Overlay._font, fontSize: 44,
                fontWeight: FontWeight.w700, color: Colors.white)),
            const SizedBox(height: 12),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: Text(card.$2, textAlign: TextAlign.center, style: const TextStyle(fontFamily: _Overlay._font,
                  fontSize: 21, height: 1.45, color: Color(0xFFE3F1EC))),
            ),
          ]),
        ),
      );
}

/// The closing card in Vasista Technologies' colours: its logo, and its email and phone for a demo or to buy.
class _Contact extends StatelessWidget {
  const _Contact(this.logo);

  final ui.Image? logo;

  static const _navy = Color(0xFF0F2E5A);
  static const _blue = Color(0xFF0881D2);
  static const _teal = Color(0xFF08798F);
  static const _font = _Overlay._font;

  @override
  Widget build(BuildContext context) => Container(
        color: Colors.white,
        child: Stack(fit: StackFit.expand, children: [
          const CustomPaint(painter: _Streaks()),
          Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              RawImage(image: logo, width: 390),
              const SizedBox(height: 44),
              const Text('Book a demo or buy Phoebix', style: TextStyle(fontFamily: _font, fontSize: 40,
                  fontWeight: FontWeight.w700, color: _navy)),
              const SizedBox(height: 10),
              const Text('Talk to us about billing, stock and GST for your pharmacy.', style: TextStyle(
                  fontFamily: _font, fontSize: 21, color: Color(0xFF4A5D78))),
              const SizedBox(height: 40),
              Row(mainAxisSize: MainAxisSize.min, children: [
                _way(Icons.mail_outline, 'info@vasista-tech.com'),
                const SizedBox(width: 28),
                _way(Icons.call_outlined, '+91 94933 59677'),
              ]),
            ]),
          ),
        ]),
      );

  Widget _way(IconData icon, String text) => Container(
        padding: const EdgeInsets.fromLTRB(14, 14, 30, 14),
        decoration: BoxDecoration(
          color: const Color(0xFFF2F6FB),
          borderRadius: BorderRadius.circular(40),
          border: Border.all(color: const Color(0xFFD6E1EE)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(shape: BoxShape.circle,
                gradient: LinearGradient(begin: Alignment.bottomLeft, end: Alignment.topRight, colors: [_teal, _blue])),
            child: Icon(icon, color: Colors.white, size: 26),
          ),
          const SizedBox(width: 18),
          Text(text, style: const TextStyle(fontFamily: _font, fontSize: 28, fontWeight: FontWeight.w600,
              color: _navy)),
        ]),
      );
}

/// The blue streak of the Vasista mark, echoed in two corners of the closing card.
class _Streaks extends CustomPainter {
  const _Streaks();

  @override
  void paint(Canvas canvas, Size size) {
    void streak(Offset tip, Offset base, double width, double opacity) {
      final along = base - tip;
      final across = Offset(-along.dy, along.dx) / along.distance * width / 2;
      final path = Path()
        ..moveTo(tip.dx, tip.dy)
        ..lineTo(base.dx + across.dx, base.dy + across.dy)
        ..lineTo(base.dx - across.dx, base.dy - across.dy)
        ..close();
      canvas.drawPath(path, Paint()
        ..shader = LinearGradient(colors: [
          _Contact._blue.withValues(alpha: opacity),
          _Contact._teal.withValues(alpha: opacity),
        ]).createShader(Rect.fromPoints(tip, base)));
    }

    final w = size.width, h = size.height;
    streak(Offset(w + 40, -60), Offset(w - 380, h * 0.42), 70, 0.16);
    streak(Offset(w + 10, h * 0.05), Offset(w - 240, h * 0.30), 26, 0.28);
    streak(Offset(-40, h + 60), Offset(380, h * 0.58), 70, 0.10);
    canvas.drawRect(Rect.fromLTWH(0, h - 14, w, 14), Paint()..color = _Contact._navy);
  }

  @override
  bool shouldRepaint(_Streaks old) => false;
}

/// A Windows-style arrow pointer, with a ring while the button is down.
class _Pointer extends CustomPainter {
  _Pointer(this.at, this.down);

  final Offset at;
  final bool down;

  @override
  void paint(Canvas canvas, Size size) {
    if (down) {
      canvas.drawCircle(at, 15, Paint()..color = const Color(0x553FB38F));
      canvas.drawCircle(at, 15, Paint()
        ..color = const Color(0xCC287B68)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2);
    }
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(0, 17)
      ..lineTo(4.2, 13)
      ..lineTo(7, 19.5)
      ..lineTo(9.8, 18.3)
      ..lineTo(7.1, 12)
      ..lineTo(12.6, 12)
      ..close();
    canvas.save();
    canvas.translate(at.dx, at.dy);
    canvas.drawShadow(path, Colors.black, 2, false);
    canvas.drawPath(path, Paint()..color = Colors.white);
    canvas.drawPath(path, Paint()
      ..color = Colors.black
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..strokeJoin = StrokeJoin.round);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Pointer old) => old.at != at || old.down != down;
}
