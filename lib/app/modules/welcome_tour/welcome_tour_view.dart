import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';

import '../../data/services/app_mode.dart';
import '../../data/services/welcome_tour.dart';
import '../../routes/admin_guard.dart';
import '../../routes/landing.dart';
import 'welcome_tour_constants.dart';

/// The tour shown once after signing in: why TripTriva exists, told over
/// five pages.
///
/// A fixed "orbit" sits behind the art and the white card stays put; only
/// the art, the big page number and the words slide, each at its own speed,
/// while the backdrop blends from one page's colours into the next. Pages
/// move on by themselves (like stories) until the person swipes.
///
/// Route argument: the route to open afterwards.
class WelcomeTourView extends StatefulWidget {
  const WelcomeTourView({super.key});

  @override
  State<WelcomeTourView> createState() => _WelcomeTourViewState();
}

class _WelcomeTourViewState extends State<WelcomeTourView>
    with TickerProviderStateMixin {
  static const _perPage = Duration(seconds: 6);

  late final AppSide _side = AppMode.side.value;
  late final List<TourSlide> _slides = TourSlides.forSide(_side);
  late final String _next = Get.arguments is String
      ? Get.arguments as String
      : AdminSession.landingRoute();

  final _pages = PageController();

  /// Endless loop driving the orbit, sparkles and the floating art.
  late final AnimationController _ambient = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  );

  /// How far the current page's story bar has filled.
  late final AnimationController _auto = AnimationController(
    vsync: this,
    duration: _perPage,
  )..addStatusListener(_onAutoDone);

  bool _calm = false;
  bool _leaving = false;

  double get _page => _pages.hasClients && _pages.position.haveDimensions
      ? _pages.page ?? 0
      : 0;

  int get _index => _page.round().clamp(0, _slides.length - 1);

  bool get _isLast => _index == _slides.length - 1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Respect "remove animations": no drifting, no auto-advance.
    _calm = MediaQuery.of(context).disableAnimations;
    if (_calm) {
      _ambient.stop();
      _auto.value = 1;
    } else if (!_ambient.isAnimating) {
      _ambient.repeat();
      _auto.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _pages.dispose();
    _ambient.dispose();
    _auto.dispose();
    super.dispose();
  }

  void _onAutoDone(AnimationStatus status) {
    if (status != AnimationStatus.completed || _calm || _isLast || _leaving) {
      return;
    }
    _goTo(_index + 1);
  }

  void _goTo(int index) => _pages.animateToPage(
    index,
    duration: const Duration(milliseconds: 650),
    curve: Curves.easeInOutCubic,
  );

  void _onPageChanged(int _) {
    HapticFeedback.selectionClick();
    if (!_calm) _auto.forward(from: 0);
  }

  bool _onScroll(ScrollNotification note) {
    // A finger on the screen pauses the timer; letting go resumes it.
    if (note is ScrollStartNotification && note.dragDetails != null) {
      _auto.stop();
    } else if (note is ScrollEndNotification && !_calm) {
      _auto.forward();
    }
    return false;
  }

  void _onNext() => _isLast ? _finish() : _goTo(_index + 1);

  Future<void> _finish() async {
    if (_leaving) return;
    _leaving = true;
    _auto.stop();
    await WelcomeTour.markSeen(_side);
    await goToLanding(_next);
  }

  /// Colour [which] (0 or 1) of the gradient at the current scroll position.
  Color _hue(int which) {
    final page = _page.clamp(0.0, _slides.length - 1.0);
    final from = _slides[page.floor()].colors;
    final to = _slides[page.ceil()].colors;
    final t = page - page.floor();
    return Color.lerp(
      which == 0 ? from.$1 : from.$2,
      which == 0 ? to.$1 : to.$2,
      t,
    )!;
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final padding = MediaQuery.paddingOf(context);
    final cardHeight = math.max(370.0, size.height * 0.46);
    final stageTop = padding.top + 56;
    final stageHeight = size.height - cardHeight - stageTop + 30;

    return PopScope(
      canPop: false,
      // Back steps through the pages, and from the first one carries on.
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _index > 0 ? _goTo(_index - 1) : _finish();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: Colors.white,
          body: AnimatedBuilder(
            animation: Listenable.merge([_pages, _ambient, _auto]),
            builder: (context, _) {
              final a = _hue(0);
              final b = _hue(1);
              return Stack(
                children: [
                  // Backdrop: the page's gradient, blending as you swipe.
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [a, b],
                        ),
                      ),
                    ),
                  ),
                  // The orbit the art floats in: fixed while pages slide.
                  Positioned(
                    top: stageTop,
                    left: 0,
                    right: 0,
                    height: stageHeight,
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _OrbitPainter(t: _ambient.value, drift: _page),
                      ),
                    ),
                  ),
                  // The white card, its wavy top edge shifting with the page.
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: cardHeight,
                    child: ClipPath(
                      clipper: _WaveClipper(phase: _page),
                      child: const ColoredBox(color: Colors.white),
                    ),
                  ),
                  // The pages: art, number and words.
                  Positioned.fill(
                    child: NotificationListener<ScrollNotification>(
                      onNotification: _onScroll,
                      child: PageView.builder(
                        controller: _pages,
                        itemCount: _slides.length,
                        onPageChanged: _onPageChanged,
                        itemBuilder: (context, i) => _SlidePage(
                          slide: _slides[i],
                          number: i + 1,
                          delta: _page - i,
                          width: size.width,
                          stageTop: stageTop,
                          stageHeight: stageHeight,
                          cardHeight: cardHeight,
                          float: _calm
                              ? 0
                              : math.sin(_ambient.value * math.pi * 6) * 9,
                        ),
                      ),
                    ),
                  ),
                  // Story bars and Skip.
                  Positioned(
                    top: padding.top + 12,
                    left: 20,
                    right: 8,
                    child: Row(
                      children: [
                        Expanded(
                          child: _StoryBars(
                            count: _slides.length,
                            index: _index,
                            progress: _auto.value,
                          ),
                        ),
                        const SizedBox(width: 8),
                        AnimatedOpacity(
                          opacity: _isLast ? 0 : 1,
                          duration: const Duration(milliseconds: 250),
                          child: TextButton(
                            onPressed: _isLast ? null : _finish,
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.white,
                            ),
                            child: const Text(
                              TourStrings.skip,
                              style: TourStyle.skip,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Counter and the next / finish button.
                  Positioned(
                    left: 28,
                    right: 24,
                    bottom: padding.bottom + 22,
                    child: Row(
                      children: [
                        _Counter(index: _index, count: _slides.length),
                        const Spacer(),
                        _NextButton(
                          colors: (a, b),
                          progress: (_page + 1) / _slides.length,
                          isLast: _isLast,
                          doneLabel: TourStrings.doneFor(_side),
                          onPressed: _onNext,
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// One page. [delta] is how far it is from the centre (−1 … 1 on screen):
/// the art lags behind the swipe, the number runs ahead, the words fade.
class _SlidePage extends StatelessWidget {
  const _SlidePage({
    required this.slide,
    required this.number,
    required this.delta,
    required this.width,
    required this.stageTop,
    required this.stageHeight,
    required this.cardHeight,
    required this.float,
  });

  final TourSlide slide;
  final int number;
  final double delta;
  final double width;
  final double stageTop;
  final double stageHeight;
  final double cardHeight;
  final double float;

  @override
  Widget build(BuildContext context) {
    final away = delta.abs().clamp(0.0, 1.0);
    final art = math.min(stageHeight * 0.52, 230.0);

    return Column(
      children: [
        SizedBox(
          height: stageTop + stageHeight - 30,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Giant outlined page number, running ahead of the swipe.
              Positioned(
                top: stageTop - 10,
                left: 18 - delta * width * 0.25,
                child: Text(
                  number.toString().padLeft(2, '0'),
                  style: TextStyle(
                    fontFamily: TourStyle.font,
                    fontSize: 150,
                    fontWeight: FontWeight.w700,
                    height: 1,
                    letterSpacing: -6,
                    foreground: Paint()
                      ..style = PaintingStyle.stroke
                      ..strokeWidth = 1.4
                      ..color = Colors.white.withValues(
                        alpha: 0.22 * (1 - away),
                      ),
                  ),
                ),
              ),
              // The art, lagging behind the swipe and gently floating.
              Positioned(
                top: stageTop + (stageHeight - art) / 2 - 20,
                left: 0,
                right: 0,
                child: Transform.translate(
                  offset: Offset(delta * width * 0.55, float),
                  child: Transform.rotate(
                    angle: delta * -0.35,
                    child: Opacity(
                      opacity: (1 - away * 1.2).clamp(0.0, 1.0),
                      child: Center(
                        child: SizedBox.square(
                          dimension: art,
                          child: SvgPicture.asset(slide.illustration),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Opacity(
            opacity: (1 - away * 1.6).clamp(0.0, 1.0),
            child: Transform.translate(
              offset: Offset(delta * width * 0.18, 0),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(28, 58, 28, 104),
                child: _SlideWords(slide: slide),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SlideWords extends StatelessWidget {
  const _SlideWords({required this.slide});

  final TourSlide slide;

  @override
  Widget build(BuildContext context) {
    final (a, b) = slide.colors;
    final gradient = LinearGradient(colors: [a, b]);

    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 18,
                height: 2,
                decoration: BoxDecoration(gradient: gradient),
              ),
              const SizedBox(width: 8),
              Text(slide.eyebrow, style: TourStyle.eyebrow.copyWith(color: a)),
            ],
          ),
          const SizedBox(height: 10),
          Text(slide.title, style: TourStyle.title),
          ShaderMask(
            blendMode: BlendMode.srcIn,
            shaderCallback: gradient.createShader,
            child: Text(slide.highlight, style: TourStyle.title),
          ),
          const SizedBox(height: 14),
          Text(slide.body, style: TourStyle.text),
        ],
      ),
    );
  }
}

/// Story-style bars: done, filling, waiting.
class _StoryBars extends StatelessWidget {
  const _StoryBars({
    required this.count,
    required this.index,
    required this.progress,
  });

  final int count;
  final int index;
  final double progress;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < count; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: SizedBox(
                height: 3.5,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ColoredBox(color: Colors.white.withValues(alpha: 0.28)),
                    FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: i < index
                          ? 1
                          : i == index
                          ? progress.clamp(0.0, 1.0)
                          : 0,
                      child: const ColoredBox(color: Colors.white),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// "03 / 05", the current number rolling in as it changes.
class _Counter extends StatelessWidget {
  const _Counter({required this.index, required this.count});

  final int index;
  final int count;

  @override
  Widget build(BuildContext context) {
    String two(int n) => n.toString().padLeft(2, '0');
    return Row(
      children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          transitionBuilder: (child, animation) => SlideTransition(
            position: Tween(
              begin: const Offset(0, 0.6),
              end: Offset.zero,
            ).animate(animation),
            child: FadeTransition(opacity: animation, child: child),
          ),
          child: Text(
            two(index + 1),
            key: ValueKey(index),
            style: TourStyle.counter,
          ),
        ),
        Text(
          ' / ${two(count)}',
          style: TourStyle.counter.copyWith(
            color: TourStyle.body.withValues(alpha: 0.5),
          ),
        ),
      ],
    );
  }
}

/// A round arrow ringed by overall progress, opening into a labelled pill
/// on the last page.
class _NextButton extends StatelessWidget {
  const _NextButton({
    required this.colors,
    required this.progress,
    required this.isLast,
    required this.doneLabel,
    required this.onPressed,
  });

  final (Color, Color) colors;
  final double progress;
  final bool isLast;
  final String doneLabel;
  final VoidCallback onPressed;

  static const _size = 62.0;

  @override
  Widget build(BuildContext context) {
    final (a, b) = colors;
    return Semantics(
      button: true,
      label: isLast ? doneLabel : TourStrings.next,
      child: CustomPaint(
        foregroundPainter: isLast
            ? null
            : _RingPainter(progress: progress, color: a),
        child: Padding(
          padding: const EdgeInsets.all(7),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 420),
            curve: Curves.easeOutBack,
            height: _size,
            width: isLast ? 214 : _size,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [a, b]),
              borderRadius: BorderRadius.circular(_size),
              boxShadow: [
                BoxShadow(
                  color: a.withValues(alpha: 0.35),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                borderRadius: BorderRadius.circular(_size),
                onTap: onPressed,
                child: ClipRect(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: AnimatedSize(
                          duration: const Duration(milliseconds: 300),
                          child: isLast
                              ? Padding(
                                  padding: const EdgeInsets.only(right: 10),
                                  child: Text(
                                    doneLabel,
                                    maxLines: 1,
                                    overflow: TextOverflow.clip,
                                    softWrap: false,
                                    style: TourStyle.button,
                                  ),
                                )
                              : const SizedBox.shrink(),
                        ),
                      ),
                      const Icon(
                        Icons.arrow_forward_rounded,
                        color: Colors.white,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final ring = rect.deflate(1.5);
    canvas.drawArc(
      ring,
      0,
      math.pi * 2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = color.withValues(alpha: 0.14),
    );
    canvas.drawArc(
      ring,
      -math.pi / 2,
      math.pi * 2 * progress.clamp(0.0, 1.0),
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.color != color;
}

/// Glow, three rings (the middle one dashed and turning), moons orbiting
/// the outer rings, and twinkling four-point stars.
class _OrbitPainter extends CustomPainter {
  _OrbitPainter({required this.t, required this.drift});

  /// 0 … 1, looping.
  final double t;

  /// The scroll position, so the orbit turns a little as pages change.
  final double drift;

  static const _stars = [
    (0.12, 0.22, 0.0, 5.0),
    (0.86, 0.16, 1.7, 4.0),
    (0.80, 0.78, 3.1, 6.0),
    (0.18, 0.84, 4.4, 3.5),
    (0.93, 0.48, 2.3, 3.0),
    (0.06, 0.55, 5.2, 3.0),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width / 2, size.height / 2 - 20);
    final base = math.min(size.width, size.height);
    final spin = t * math.pi * 2;

    // Soft glow behind the art.
    canvas.drawCircle(
      centre,
      base * 0.42,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.white.withValues(alpha: 0.26),
            Colors.white.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: centre, radius: base * 0.42)),
    );

    final line = Paint()
      ..style = PaintingStyle.stroke
      ..color = Colors.white;

    final inner = base * 0.30;
    final middle = base * 0.39;
    final outer = base * 0.48;

    canvas.drawCircle(
      centre,
      inner,
      line
        ..strokeWidth = 1
        ..color = Colors.white.withValues(alpha: 0.20),
    );
    canvas.drawCircle(
      centre,
      outer,
      line
        ..strokeWidth = 1
        ..color = Colors.white.withValues(alpha: 0.12),
    );

    // Dashed middle ring, turning with time and with the swipe.
    const dashes = 56;
    final dashPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withValues(alpha: 0.38);
    final turn = spin * 0.5 + drift * 0.6;
    final rect = Rect.fromCircle(center: centre, radius: middle);
    for (var i = 0; i < dashes; i++) {
      canvas.drawArc(
        rect,
        turn + i * (math.pi * 2 / dashes),
        math.pi * 2 / dashes * 0.45,
        false,
        dashPaint,
      );
    }

    // Moons.
    final moon = Paint()..color = Colors.white;
    Offset on(double radius, double angle) =>
        centre + Offset(math.cos(angle) * radius, math.sin(angle) * radius);
    canvas.drawCircle(on(outer, spin + drift), 4.5, moon);
    canvas.drawCircle(
      on(outer, spin + math.pi + drift),
      2.5,
      moon..color = Colors.white.withValues(alpha: 0.7),
    );
    canvas.drawCircle(
      on(middle, -spin * 2 + 1.2),
      3,
      moon..color = Colors.white.withValues(alpha: 0.85),
    );

    // Twinkling stars.
    for (final (x, y, phase, radius) in _stars) {
      final glow = 0.25 + 0.75 * math.sin(spin * 2 + phase).abs();
      _star(
        canvas,
        Offset(size.width * x, size.height * y),
        radius,
        Paint()..color = Colors.white.withValues(alpha: glow * 0.9),
      );
    }
  }

  void _star(Canvas canvas, Offset c, double r, Paint paint) {
    final s = r * 0.28;
    final path = Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx + s, c.dy - s, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx + s, c.dy + s, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx - s, c.dy + s, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx - s, c.dy - s, c.dx, c.dy - r)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_OrbitPainter old) => old.t != t || old.drift != drift;
}

/// The card's top edge: a soft wave whose crest drifts as pages change.
class _WaveClipper extends CustomClipper<Path> {
  _WaveClipper({required this.phase});

  final double phase;

  @override
  Path getClip(Size size) {
    final w = size.width;
    final shift = math.sin(phase * math.pi / 2) * 22;
    return Path()
      ..moveTo(0, 30 + shift * 0.5)
      ..cubicTo(
        w * 0.28,
        -14 - shift,
        w * 0.62,
        62 + shift,
        w,
        10 - shift * 0.4,
      )
      ..lineTo(w, size.height)
      ..lineTo(0, size.height)
      ..close();
  }

  @override
  bool shouldReclip(_WaveClipper old) => old.phase != phase;
}
