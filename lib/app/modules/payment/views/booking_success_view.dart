import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../data/constants/api_endpoints.dart';
import '../constants/payment_constants.dart';
import '../controllers/payment_controller.dart';

/// "Reservation successful" — the listing photo with a white sheet over it,
/// played as in the design recording:
///
/// 1. the sheet rises into place;
/// 2. SUCCESS slides up into view and the buttons fade in;
/// 3. a dot in the sheet's notch grows into the gradient badge;
/// 4. the tick draws itself and confetti bursts round the badge;
/// 5. the message and booking ID fade in;
/// 6. the photo takes on the brand tint.
///
/// Everything hangs off [BookingSuccessController.reveal]; each step is an
/// [Interval] of it.
class BookingSuccessView extends GetView<BookingSuccessController> {
  const BookingSuccessView({super.key});

  // Steps of the reveal, as fractions of its duration.
  static const _sheetIn = Interval(0, 0.18, curve: Curves.easeOutCubic);
  static const _titleIn = Interval(0.12, 0.32, curve: Curves.easeOutCubic);
  static const _buttonsIn = Interval(0.14, 0.34, curve: Curves.easeOut);
  static const _badgeGrow = Interval(0.22, 0.5, curve: Curves.easeOutBack);
  static const _shadowIn = Interval(0.36, 0.52, curve: Curves.easeOut);
  static const _tickDraw = Interval(0.52, 0.7, curve: Curves.easeInOut);
  static const _confetti = Interval(0.54, 0.86, curve: Curves.easeOutCubic);
  static const _detailsIn = Interval(0.58, 0.8, curve: Curves.easeOut);
  static const _tintIn = Interval(0.62, 1, curve: Curves.easeInOut);

  @override
  Widget build(BuildContext context) {
    final reveal = controller.reveal;
    // Reduced motion: show the finished screen straight away.
    if (MediaQuery.disableAnimationsOf(context) && !reveal.isCompleted) {
      reveal.value = 1;
    }
    Animation<double> step(Interval interval) =>
        CurvedAnimation(parent: reveal, curve: interval);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: PaymentPalette.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) controller.goToExplore();
        },
        child: Scaffold(
          backgroundColor: PaymentPalette.white,
          body: LayoutBuilder(
            builder: (context, constraints) {
              // The photo takes the top ~35%, as in the design.
              final heroHeight = (constraints.maxHeight * 0.35).clamp(
                200.0,
                340.0,
              );
              final sheetTop = heroHeight - _Layout.sheetRadius;

              // fit: expand — without it the Stack sizes itself to the photo
              // and clips everything below it (the old "half a screen").
              return Stack(
                fit: StackFit.expand,
                children: [
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: heroHeight,
                    child: _Hero(
                      url: controller.args.imageUrl,
                      tint: step(_tintIn),
                    ),
                  ),
                  Positioned.fill(
                    top: sheetTop,
                    child: _Sheet(
                      rise: step(_sheetIn),
                      child: _Details(
                        controller: controller,
                        title: step(_titleIn),
                        buttons: step(_buttonsIn),
                        details: step(_detailsIn),
                      ),
                    ),
                  ),
                  Positioned(
                    // Centred on the sheet's top edge, like the notch.
                    top: sheetTop - _Layout.badgeArea / 2,
                    left: 0,
                    right: 0,
                    height: _Layout.badgeArea,
                    child: _Badge(
                      rise: step(_sheetIn),
                      grow: step(_badgeGrow),
                      shadow: step(_shadowIn),
                      tick: step(_tickDraw),
                      confetti: step(_confetti),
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

abstract final class _Layout {
  static const sheetRadius = 32.0;

  /// The gradient circle.
  static const badge = 116.0;

  /// The white notch round it.
  static const notch = 152.0;

  /// Room for the confetti burst around the notch.
  static const badgeArea = 260.0;

  /// Space under the sheet's top edge before the title.
  static const titleTop = badge / 2 + 44;
}

class _Hero extends StatelessWidget {
  const _Hero({required this.url, required this.tint});

  final String? url;

  /// The brand wash over the photo, at the end of the reveal.
  final Animation<double> tint;

  @override
  Widget build(BuildContext context) {
    final image = ApiConfig.mediaUrl(url);
    const placeholder = DecoratedBox(
      decoration: BoxDecoration(gradient: PaymentGradients.header),
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        if (image.isEmpty)
          placeholder
        else
          Image.network(
            image,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => placeholder,
          ),
        FadeTransition(
          opacity: tint,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  PaymentPalette.green.withValues(alpha: 0.35),
                  const Color(0xFF7FE0C8).withValues(alpha: 0.45),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The white sheet, rising into place.
class _Sheet extends StatelessWidget {
  const _Sheet({required this.rise, required this.child});

  final Animation<double> rise;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: rise,
      builder: (context, child) => Transform.translate(
        offset: Offset(0, (1 - rise.value) * 80),
        child: child,
      ),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: PaymentPalette.white,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(_Layout.sheetRadius),
          ),
        ),
        child: child,
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({
    required this.rise,
    required this.grow,
    required this.shadow,
    required this.tick,
    required this.confetti,
  });

  final Animation<double> rise;
  final Animation<double> grow;
  final Animation<double> shadow;
  final Animation<double> tick;
  final Animation<double> confetti;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([rise, grow, shadow, tick, confetti]),
      builder: (context, _) {
        // From a small dot to the full circle; easeOutBack overshoots a touch.
        final circle = _Layout.badge * (0.18 + 0.82 * grow.value);
        return Transform.translate(
          offset: Offset(0, (1 - rise.value) * 80),
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              // Confetti sits behind the notch, bursting out from it.
              Positioned.fill(
                child: CustomPaint(
                  painter: _ConfettiPainter(progress: confetti.value),
                ),
              ),
              // The white notch the badge sits in.
              Opacity(
                opacity: rise.value,
                child: Container(
                  width: _Layout.notch,
                  height: _Layout.notch,
                  decoration: const BoxDecoration(
                    color: PaymentPalette.white,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              // Soft shadow under the circle.
              Transform.translate(
                offset: const Offset(0, _Layout.badge / 2 + 2),
                child: Opacity(
                  opacity: shadow.value,
                  child: Container(
                    width: _Layout.badge * 0.95,
                    height: 16,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: const [
                        // A soft blur, not a bar: the box itself is clear.
                        BoxShadow(
                          color: Color(0x26000000),
                          blurRadius: 14,
                          spreadRadius: -4,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (grow.value > 0)
                Semantics(
                  label: 'Booking confirmed',
                  child: SizedBox.square(
                    dimension: circle,
                    child: DecoratedBox(
                      decoration: const BoxDecoration(
                        gradient: PaymentGradients.header,
                        shape: BoxShape.circle,
                      ),
                      child: CustomPaint(
                        painter: _TickPainter(progress: tick.value),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// A white tick, drawn stroke by stroke as [progress] goes 0 → 1.
class _TickPainter extends CustomPainter {
  const _TickPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final s = size.shortestSide;
    final path = Path()
      ..moveTo(s * 0.29, s * 0.52)
      ..lineTo(s * 0.44, s * 0.67)
      ..lineTo(s * 0.72, s * 0.36);

    final metric = path.computeMetrics().first;
    final drawn = metric.extractPath(0, metric.length * progress);
    canvas.drawPath(
      drawn,
      Paint()
        ..color = PaymentPalette.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.085
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_TickPainter old) => old.progress != progress;
}

/// Bits of confetti flying out from behind the badge and settling round it:
/// dots, dashes, triangles and curls in the design's colours.
class _ConfettiPainter extends CustomPainter {
  const _ConfettiPainter({required this.progress});

  final double progress;

  static const _colors = [
    Color(0xFFE53935),
    Color(0xFFFFB300),
    Color(0xFF8E24AA),
    PaymentPalette.green,
    PaymentPalette.blue,
    Color(0xFF26C6A6),
  ];

  /// (angle in degrees, distance from centre, shape, colour, spin).
  /// Mostly above and beside the badge, where the photo is.
  static const _pieces = <(double, double, int, int, double)>[
    (-200, 116, 0, 2, 0.4),
    (-185, 98, 1, 0, 1.2),
    (-168, 122, 3, 4, -0.6),
    (-152, 104, 2, 1, 0.8),
    (-138, 126, 0, 3, 0),
    (-124, 100, 1, 2, -1),
    (-110, 120, 3, 5, 0.5),
    (-97, 110, 2, 0, 1.4),
    (-84, 124, 0, 1, 0),
    (-70, 100, 1, 4, 0.9),
    (-56, 122, 3, 2, -0.8),
    (-42, 104, 2, 3, 0.3),
    (-28, 124, 0, 0, 0),
    (-14, 100, 1, 5, -1.2),
    (2, 118, 2, 2, 0.6),
    (18, 102, 0, 1, 0),
    (-215, 100, 2, 3, -0.4),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final centre = size.center(Offset.zero);
    // Pieces fade in fast, then the burst eases out to rest.
    final opacity = (progress * 4).clamp(0.0, 1.0);

    for (final (degrees, distance, shape, colour, spin) in _pieces) {
      final angle = degrees * math.pi / 180;
      final reach =
          _Layout.badge / 2 + (distance - _Layout.badge / 2) * progress;
      final at = centre + Offset(math.cos(angle), math.sin(angle)) * reach;
      final paint = Paint()
        ..color = _colors[colour].withValues(alpha: opacity)
        ..strokeCap = StrokeCap.round;

      canvas.save();
      canvas.translate(at.dx, at.dy);
      canvas.rotate(angle + spin * progress * math.pi);
      switch (shape) {
        case 0: // dot
          canvas.drawCircle(Offset.zero, 3.5, paint);
        case 1: // dash
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              const Rect.fromLTWH(-6, -1.75, 12, 3.5),
              const Radius.circular(2),
            ),
            paint,
          );
        case 2: // triangle
          canvas.drawPath(
            Path()
              ..moveTo(0, -5)
              ..lineTo(4.5, 3.5)
              ..lineTo(-4.5, 3.5)
              ..close(),
            paint,
          );
        default: // curl
          canvas.drawArc(
            const Rect.fromLTWH(-6, -6, 12, 12),
            0,
            math.pi * 1.3,
            false,
            paint
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2,
          );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.progress != progress;
}

class _Details extends StatelessWidget {
  const _Details({
    required this.controller,
    required this.title,
    required this.buttons,
    required this.details,
  });

  final BookingSuccessController controller;
  final Animation<double> title;
  final Animation<double> buttons;
  final Animation<double> details;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          PaymentSizes.pagePadding,
          _Layout.titleTop,
          PaymentSizes.pagePadding,
          12,
        ),
        child: Column(
          children: [
            // Scrolls on a very small screen or with a large font, instead
            // of pushing the buttons off.
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    // Slides up from behind its own bottom edge.
                    ClipRect(
                      child: SlideTransition(
                        position: Tween(
                          begin: const Offset(0, 1),
                          end: Offset.zero,
                        ).animate(title),
                        child: FadeTransition(
                          opacity: title,
                          child: const Text(
                            PaymentStrings.success,
                            style: PaymentStyle.successTitle,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    _FadeUp(
                      animation: details,
                      child: const Text(
                        PaymentStrings.bookingCompleted,
                        textAlign: TextAlign.center,
                        style: PaymentStyle.successBody,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            _FadeUp(
              animation: details,
              child: InkWell(
                onTap: controller.copyBookingId,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 8,
                    horizontal: 4,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          PaymentStrings.bookingId(controller.args.bookingId),
                          style: PaymentStyle.bookingId,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(
                        Icons.copy,
                        size: 16,
                        color: PaymentPalette.blue,
                        semanticLabel: 'Copy booking ID',
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            _FadeUp(
              animation: buttons,
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: controller.goToExplore,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(
                          PaymentSizes.buttonHeight,
                        ),
                        side: const BorderSide(color: PaymentPalette.green),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            PaymentSizes.buttonRadius,
                          ),
                        ),
                      ),
                      child: const Text(
                        PaymentStrings.goToExplore,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: PaymentStyle.outlineButton,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: PaymentGradients.prime,
                        borderRadius: BorderRadius.circular(
                          PaymentSizes.buttonRadius,
                        ),
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: controller.goToReserve,
                          borderRadius: BorderRadius.circular(
                            PaymentSizes.buttonRadius,
                          ),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              minHeight: PaymentSizes.buttonHeight,
                            ),
                            child: const Center(
                              heightFactor: 1,
                              child: Padding(
                                padding: EdgeInsets.symmetric(horizontal: 8),
                                child: Text(
                                  PaymentStrings.goToReserve,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: PaymentStyle.button,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Fades in while rising a few pixels.
class _FadeUp extends StatelessWidget {
  const _FadeUp({required this.animation, required this.child});

  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, 0.4),
          end: Offset.zero,
        ).animate(animation),
        child: child,
      ),
    );
  }
}
