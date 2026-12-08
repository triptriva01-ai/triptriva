import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../data/models/admin_models.dart';
import '../constants/admin_constants.dart';
import '../controllers/admin_controller.dart';
import 'admin_cards.dart';
import 'admin_shell.dart';

/// Dates and amounts written the way people read them: "3 Dec", "₹1.2L".
abstract final class IncomeFormat {
  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  static String month(DateTime d) => _months[d.month - 1];

  /// "3 Dec".
  static String day(DateTime d) => '${d.day} ${month(d)}';

  /// "Fri, 3 Dec 2026".
  static String longDay(DateTime d) =>
      '${_weekdays[d.weekday - 1]}, ${day(d)} ${d.year}';

  /// "7 Nov – 6 Dec", or "1–6 Dec" within one month.
  static String range(DateTime from, DateTime to) {
    if (from.year == to.year && from.month == to.month) {
      return from.day == to.day
          ? day(to)
          : '${from.day}–${to.day} ${month(to)}';
    }
    return '${day(from)} – ${day(to)}';
  }

  /// Short axis amounts in Indian units: ₹0, ₹500, ₹2.5K, ₹1.2L, ₹3Cr.
  static String compact(double amount) {
    String trim(double v) {
      final s = v.toStringAsFixed(v >= 10 ? 0 : 1);
      return s.endsWith('.0') ? s.substring(0, s.length - 2) : s;
    }

    if (amount >= 1e7) return '₹${trim(amount / 1e7)}Cr';
    if (amount >= 1e5) return '₹${trim(amount / 1e5)}L';
    if (amount >= 1e3) return '₹${trim(amount / 1e3)}K';
    return '₹${amount.round()}';
  }
}

/// The notes under the "this month" and "this year" figures, saying which
/// dates they cover and what the month is compared with. Shared by the
/// admin and partner Revenue screens.
abstract final class IncomeNotes {
  /// Today in India, where the server draws its month and year lines.
  static DateTime? indiaToday(RevenueSummary summary) {
    final asOf = summary.asOf;
    if (asOf == null) return null;
    final local = asOf.toUtc().add(const Duration(hours: 5, minutes: 30));
    return DateTime(local.year, local.month, local.day);
  }

  /// "This month so far" against the same days last month: a caption when
  /// there is no percentage, and a note such as "1–6 Dec · vs ₹12,000 on
  /// 1–6 Nov".
  static ({String? caption, String? note}) month(RevenueSummary summary) {
    final today = indiaToday(summary);
    final thisMonth = today == null
        ? ''
        : '${IncomeFormat.range(DateTime(today.year, today.month), today)} · ';

    String sameDays = 'the same days last month';
    if (today != null) {
      final lastMonthEnd = DateTime(today.year, today.month, 0);
      final upTo = math.min(today.day, lastMonthEnd.day);
      sameDays = IncomeFormat.range(
        DateTime(lastMonthEnd.year, lastMonthEnd.month),
        DateTime(lastMonthEnd.year, lastMonthEnd.month, upTo),
      );
    }

    if (summary.monthGrowthPercent != null) {
      return (
        caption: null,
        note:
            '${thisMonth}vs ${AdminBaseController.formatRupees(summary.previousPeriodTotal)} '
            'on $sameDays',
      );
    }
    return (
      caption: summary.monthTotal == 0 ? 'No income yet' : 'Nothing to compare',
      note: '${thisMonth}no income on $sameDays',
    );
  }

  /// "1 Jan – 6 Dec 2026".
  static String? year(RevenueSummary summary) {
    final today = indiaToday(summary);
    if (today == null) return null;
    return '${IncomeFormat.range(DateTime(today.year), today)} ${today.year}';
  }
}

/// "Income over time": total for the chosen range and how it compares with
/// the period before, then a chart of each day's income with amounts up the
/// side and dates along the bottom, then best day, daily average and how
/// many days had sales. Touch the chart to read any day.
class AdminIncomeChart extends StatelessWidget {
  const AdminIncomeChart({
    required this.points,
    required this.previousTotal,
    required this.days,
    required this.loading,
    required this.onRange,
    this.ranges = AdminRevenueController.curveRanges,
    this.description = 'Money paid by guests each day, after refunds.',
    this.framed = true,
    super.key,
  });

  final List<RevenuePoint> points;
  final double? previousTotal;
  final int days;
  final bool loading;
  final ValueChanged<int> onRange;

  /// The range chips, in days.
  final List<int> ranges;

  /// The line under the title saying what the figures are.
  final String description;

  /// Whether to sit on the admin card; false when the caller has its own.
  final bool framed;

  @override
  Widget build(BuildContext context) {
    final content = _content();
    return framed ? AdminCard(child: content) : content;
  }

  Widget _content() {
    final total = points.fold<double>(0, (sum, p) => sum + p.value);
    final first = points.isEmpty ? null : points.first.date;
    final last = points.isEmpty ? null : points.last.date;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(description, style: AdminStyle.cardMeta),
        const SizedBox(height: 12),
        _RangeChips(ranges: ranges, selected: days, onSelected: onRange),
        const SizedBox(height: 18),
        Text(
          first != null && last != null
              ? 'Last $days days · ${IncomeFormat.range(first, last)}'
              : 'Last $days days',
          style: AdminStyle.statCaption,
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            AdminBaseController.formatRupees(total),
            style: AdminStyle.statValue,
          ),
        ),
        const SizedBox(height: 6),
        _Comparison(
          total: total,
          previous: previousTotal,
          days: days,
          start: first,
        ),
        const SizedBox(height: 20),
        AnimatedOpacity(
          opacity: loading ? 0.35 : 1,
          duration: const Duration(milliseconds: 200),
          child: points.length < 2
              ? const SizedBox(
                  height: 190,
                  child: Center(
                    child: Text(
                      'Not enough data yet',
                      style: AdminStyle.cardMeta,
                    ),
                  ),
                )
              : _InteractiveChart(points: points, empty: total == 0),
        ),
        if (points.isNotEmpty && total > 0) ...[
          const SizedBox(height: 18),
          const Divider(height: 1),
          const SizedBox(height: 14),
          _Highlights(points: points, total: total),
        ],
      ],
    );
  }
}

class _RangeChips extends StatelessWidget {
  const _RangeChips({
    required this.ranges,
    required this.selected,
    required this.onSelected,
  });

  final List<int> ranges;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final days in ranges) ...[
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text('$days days'),
              selected: days == selected,
              showCheckmark: false,
              onSelected: (_) => onSelected(days),
              labelStyle: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: days == selected
                    ? AdminPalette.white
                    : AdminPalette.chipInactive,
              ),
              selectedColor: AdminPalette.green,
              backgroundColor: AdminPalette.white,
              side: BorderSide(
                color: days == selected
                    ? AdminPalette.green
                    : AdminPalette.hairline,
              ),
              shape: const StadiumBorder(),
              visualDensity: VisualDensity.compact,
            ),
          ),
        ],
      ],
    );
  }
}

/// "↑ 12% vs ₹40,000 in the previous 30 days (8 Oct – 6 Nov)".
class _Comparison extends StatelessWidget {
  const _Comparison({
    required this.total,
    required this.previous,
    required this.days,
    required this.start,
  });

  final double total;
  final double? previous;
  final int days;
  final DateTime? start;

  @override
  Widget build(BuildContext context) {
    final before = previous;
    final from = start?.subtract(Duration(days: days));
    final to = start?.subtract(const Duration(days: 1));
    final when = from != null && to != null
        ? ' (${IncomeFormat.range(from, to)})'
        : '';

    if (before == null) return const SizedBox.shrink();
    if (before == 0) {
      return Text(
        total == 0
            ? 'No income in this period or the $days days before it.'
            : 'No income in the previous $days days$when to compare with.',
        style: AdminStyle.cardMeta,
      );
    }
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 6,
      children: [
        TrendBadge(percent: (total - before) / before * 100),
        Text(
          'vs ${AdminBaseController.formatRupees(before)} in the '
          'previous $days days$when',
          style: AdminStyle.cardMeta,
        ),
      ],
    );
  }
}

class _Highlights extends StatelessWidget {
  const _Highlights({required this.points, required this.total});

  final List<RevenuePoint> points;
  final double total;

  @override
  Widget build(BuildContext context) {
    final best = points.reduce((a, b) => b.value > a.value ? b : a);
    final withSales = points.where((p) => p.value > 0).length;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Fact(
          label: 'Best day',
          value: AdminBaseController.formatRupees(best.value),
          detail: best.date == null ? '' : IncomeFormat.day(best.date!),
        ),
        _Fact(
          label: 'Daily average',
          value: AdminBaseController.formatRupees(total / points.length),
          detail: 'per day',
        ),
        _Fact(
          label: 'Days with sales',
          value: '$withSales',
          detail: 'of ${points.length} days',
        ),
      ],
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.value, required this.detail});

  final String label;
  final String value;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AdminStyle.cardMeta),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, style: AdminStyle.cardTitle),
          ),
          if (detail.isNotEmpty) Text(detail, style: AdminStyle.cardMeta),
        ],
      ),
    );
  }
}

/// The chart. Touch or drag across it to read a day; let go to clear.
class _InteractiveChart extends StatefulWidget {
  const _InteractiveChart({required this.points, required this.empty});

  final List<RevenuePoint> points;
  final bool empty;

  @override
  State<_InteractiveChart> createState() => _InteractiveChartState();
}

class _InteractiveChartState extends State<_InteractiveChart> {
  static const _plotHeight = 170.0;
  static const _axisWidth = 46.0;

  int? _selected;

  @override
  void didUpdateWidget(_InteractiveChart old) {
    super.didUpdateWidget(old);
    if (old.points.length != widget.points.length) _selected = null;
  }

  void _pick(Offset local, double width) {
    final count = widget.points.length;
    final x = (local.dx - _axisWidth).clamp(0.0, width - _axisWidth);
    final index = (x / (width - _axisWidth) * (count - 1)).round();
    if (index != _selected) {
      HapticFeedback.selectionClick();
      setState(() => _selected = index);
    }
  }

  @override
  Widget build(BuildContext context) {
    final points = widget.points;
    final values = [for (final p in points) p.value];
    final top = _niceCeiling(values.fold<double>(0, math.max));

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final selected = _selected;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Reading for the touched day, or a hint.
            SizedBox(
              height: 34,
              child: selected == null
                  ? Text(
                      widget.empty
                          ? 'No income on any day in this period yet.'
                          : 'Touch the chart to see any day.',
                      style: AdminStyle.cardMeta,
                    )
                  // Fixed height so the chart doesn't jump while dragging;
                  // the two lines shrink to fit it (large system fonts too).
                  : FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.topLeft,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            points[selected].date == null
                                ? points[selected].label
                                : IncomeFormat.longDay(points[selected].date!),
                            style: AdminStyle.cardMeta,
                          ),
                          Text(
                            AdminBaseController.formatRupees(
                              points[selected].value,
                            ),
                            style: AdminStyle.cardTitle.copyWith(height: 1.2),
                          ),
                        ],
                      ),
                    ),
            ),
            const SizedBox(height: 8),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (d) => _pick(d.localPosition, width),
              onHorizontalDragStart: (d) => _pick(d.localPosition, width),
              onHorizontalDragUpdate: (d) => _pick(d.localPosition, width),
              onHorizontalDragEnd: (_) => setState(() => _selected = null),
              child: SizedBox(
                height: _plotHeight,
                width: width,
                child: CustomPaint(
                  painter: _ChartPainter(
                    values: values,
                    top: top,
                    selected: selected,
                    axisWidth: _axisWidth,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.only(left: _axisWidth),
              child: _DateAxis(points: points),
            ),
          ],
        );
      },
    );
  }

  /// A round number at or above [max] that splits evenly into 4 gridlines.
  static double _niceCeiling(double max) {
    if (max <= 0) return 1000;
    final step = max / 4;
    final magnitude = math.pow(10, (math.log(step) / math.ln10).floor());
    for (final m in const [1, 2, 2.5, 5, 10]) {
      final nice = m * magnitude;
      if (nice >= step) return nice * 4;
    }
    return max;
  }
}

/// Four or five dates spread under the plot, first and last always shown.
class _DateAxis extends StatelessWidget {
  const _DateAxis({required this.points});

  final List<RevenuePoint> points;

  @override
  Widget build(BuildContext context) {
    final last = points.length - 1;
    final slots = points.length <= 7 ? points.length : 5;
    final indices = {
      for (var s = 0; s < slots; s++)
        slots == 1 ? 0 : (s * last / (slots - 1)).round(),
    }.toList();

    String label(RevenuePoint p) =>
        p.date == null ? p.label : IncomeFormat.day(p.date!);

    return SizedBox(
      height: 16,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              for (final i in indices)
                Positioned(
                  // Centred under its point; the ends hug the edges.
                  left: i == 0 ? 0 : null,
                  right: i == last ? 0 : null,
                  child: i == 0 || i == last
                      ? Text(label(points[i]), style: _axisStyle)
                      : const SizedBox.shrink(),
                ),
              for (final i in indices)
                if (i != 0 && i != last)
                  Positioned(
                    left: w * i / last - 24,
                    width: 48,
                    child: Text(
                      label(points[i]),
                      textAlign: TextAlign.center,
                      style: _axisStyle,
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }
}

const _axisStyle = TextStyle(
  color: AdminPalette.muted,
  fontSize: 10.5,
  fontWeight: FontWeight.w500,
);

class _ChartPainter extends CustomPainter {
  _ChartPainter({
    required this.values,
    required this.top,
    required this.selected,
    required this.axisWidth,
  });

  final List<double> values;

  /// The amount at the top gridline; the bottom one is ₹0.
  final double top;
  final int? selected;
  final double axisWidth;

  static const _line = AdminPalette.green;

  @override
  void paint(Canvas canvas, Size size) {
    final plotLeft = axisWidth;
    final plotWidth = size.width - axisWidth;
    const headroom = 6.0;
    final plotHeight = size.height - headroom;

    // Gridlines with their amounts.
    final grid = Paint()
      ..color = AdminPalette.softBorder
      ..strokeWidth = 1;
    for (var g = 0; g <= 4; g++) {
      final y = headroom + plotHeight * (1 - g / 4);
      canvas.drawLine(Offset(plotLeft, y), Offset(size.width, y), grid);
      final text = TextPainter(
        text: TextSpan(
          text: IncomeFormat.compact(top * g / 4),
          style: _axisStyle,
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: axisWidth - 6);
      text.paint(canvas, Offset(0, y - text.height / 2));
    }

    Offset at(int i) => Offset(
      plotLeft + plotWidth * i / (values.length - 1),
      headroom + plotHeight * (1 - (values[i] / top).clamp(0.0, 1.0)),
    );

    // Smooth line, never dipping below ₹0 between points.
    final path = Path()..moveTo(at(0).dx, at(0).dy);
    for (var i = 1; i < values.length; i++) {
      final a = at(i - 1);
      final b = at(i);
      final mid = (a.dx + b.dx) / 2;
      path.cubicTo(mid, a.dy, mid, b.dy, b.dx, b.dy);
    }

    final fill = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(plotLeft, size.height)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_line.withValues(alpha: 0.28), _line.withValues(alpha: 0)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = _line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );

    // Today: a dot at the end of the line.
    final today = at(values.length - 1);
    canvas.drawCircle(today, 4, Paint()..color = _line);

    final pick = selected;
    if (pick != null && pick >= 0 && pick < values.length) {
      final p = at(pick);
      canvas.drawLine(
        Offset(p.dx, headroom),
        Offset(p.dx, size.height),
        Paint()
          ..color = _line.withValues(alpha: 0.35)
          ..strokeWidth = 1,
      );
      canvas.drawCircle(p, 10, Paint()..color = _line.withValues(alpha: 0.15));
      canvas.drawCircle(p, 5, Paint()..color = _line);
      canvas.drawCircle(p, 2, Paint()..color = AdminPalette.white);
    }
  }

  @override
  bool shouldRepaint(_ChartPainter old) =>
      old.values != values || old.top != top || old.selected != selected;
}
