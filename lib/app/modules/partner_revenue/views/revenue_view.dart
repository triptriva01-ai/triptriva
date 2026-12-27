import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../widgets/partner/partner_bottom_nav.dart';
import '../../../widgets/partner/partner_shell_header.dart';
import '../../../widgets/partner/partner_theme.dart';
import '../../../data/models/admin_models.dart' show RevenueSummary;
import '../../admin/widgets/admin_cards.dart' show TrendBadge;
import '../../admin/widgets/admin_income_chart.dart';
import '../controllers/revenue_controller.dart';

/// Partner-side Page 04 — Revenue.
class RevenueView extends GetView<RevenueController> {
  const RevenueView({super.key});

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: PartnerPalette.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: PartnerPalette.white,
        body: Column(
          children: [
            Obx(
              () => PartnerShellHeader(
                name: controller.partnerName.value,
                onNotificationsTap: controller.openNotifications,
                onProfileTap: controller.openProfile,
                tabs: const [],
                selectedTab: 0,
                onTabSelected: (_) {},
              ),
            ),
            Expanded(
              child: Obx(() {
                if (controller.isLoading.value) {
                  return const Center(child: CircularProgressIndicator());
                }
                return ListView(
                  padding: const EdgeInsets.fromLTRB(
                    PartnerSizes.pagePadding,
                    24,
                    PartnerSizes.pagePadding,
                    24,
                  ),
                  children: [
                    _SummaryCards(summary: controller.summary.value),
                    const SizedBox(height: 17),
                    _ChartCard(controller: controller),
                    const SizedBox(height: 20),
                    const Text('Bookings', style: PartnerStyle.sectionTitle),
                    const SizedBox(height: 20),
                    if (controller.entries.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 40),
                        child: Center(
                          child: Text(
                            'No bookings in this period',
                            style: PartnerStyle.rowCaption,
                          ),
                        ),
                      )
                    else ...[
                      for (final entry in controller.visibleEntries) ...[
                        _RevenueEntryCard(entry: entry),
                        const SizedBox(height: 16),
                      ],
                      if (controller.hasMoreEntries)
                        Center(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: controller.toggleExpanded,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  controller.isExpanded.value
                                      ? 'Show less'
                                      : 'Show more',
                                  style: const TextStyle(
                                    color: PartnerPalette.black,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w300,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Icon(
                                  controller.isExpanded.value
                                      ? Icons.keyboard_arrow_up
                                      : Icons.keyboard_arrow_down,
                                  color: PartnerPalette.muted,
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ],
                );
              }),
            ),
          ],
        ),
        bottomNavigationBar: Obx(
          () => PartnerBottomNav(
            currentIndex: controller.currentTab.value,
            onTap: controller.onTabSelected,
          ),
        ),
      ),
    );
  }
}

/// "This month so far" with its trend against the same days of last month,
/// and "This year" — each with a line saying which dates it covers.
class _SummaryCards extends StatelessWidget {
  const _SummaryCards({required this.summary});

  final RevenueSummary summary;

  @override
  Widget build(BuildContext context) {
    final month = IncomeNotes.month(summary);
    final year = IncomeNotes.year(summary);

    return IntrinsicHeight(
      // Keeps the pair level whichever figure is taller.
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _MetricCard(
              label: 'This month so far',
              value: RevenueController.formatRupees(summary.monthTotal),
              footer: summary.monthGrowthPercent != null
                  ? TrendBadge(percent: summary.monthGrowthPercent!)
                  : Text(
                      month.caption ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: PartnerStyle.metricLabel,
                    ),
              note: month.note,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: _MetricCard(
              label: 'This year',
              value: RevenueController.formatRupees(summary.yearTotal),
              footer: Text(
                summary.bookingCount == 1
                    ? '1 Booking'
                    : '${summary.bookingCount} Bookings',
                style: PartnerStyle.metricLabel,
              ),
              note: year,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.footer,
    this.note,
  });

  final String label;
  final String value;
  final Widget footer;

  /// Muted line underneath: the dates covered, and what it's compared with.
  final String? note;

  @override
  Widget build(BuildContext context) {
    return Container(
      // The pair of cards sit side by side, so this is a minimum height that
      // keeps them even; either can grow for a longer figure.
      constraints: const BoxConstraints(minHeight: 104),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        border: Border.all(color: PartnerPalette.border),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label.toUpperCase(),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: PartnerStyle.metricLabel,
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, style: PartnerStyle.metricValue),
          ),
          const SizedBox(height: 8),
          footer,
          if (note != null) ...[
            const SizedBox(height: 4),
            Text(
              note!,
              style: PartnerStyle.metricLabel.copyWith(
                fontSize: 11,
                color: PartnerPalette.mutedStrong,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// "Income over time": the same chart as the admin dashboard, over this
/// partner's listings — range chips, total with dates, the change against
/// the period before, a chart with amounts and dates, and highlights.
class _ChartCard extends StatelessWidget {
  const _ChartCard({required this.controller});

  final RevenueController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: PartnerPalette.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: PartnerPalette.black.withValues(alpha: 0.05),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Income over time',
            style: TextStyle(
              color: Color(0xFF1A1B1F),
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Obx(
            () => AdminIncomeChart(
              framed: false,
              points: controller.curve.toList(),
              previousTotal: controller.previousCurveTotal.value,
              days: controller.curveDays.value,
              loading: controller.isCurveLoading.value,
              onRange: controller.selectCurveRange,
              ranges: RevenueController.curveRanges,
              description:
                  'What you earned from your listings each day, at your own '
                  'prices, after refunds. Your payout is this minus TCS if '
                  'you are GST-registered.',
            ),
          ),
        ],
      ),
    );
  }
}

class _RevenueEntryCard extends StatelessWidget {
  const _RevenueEntryCard({required this.entry});

  final RevenueEntry entry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: PartnerPalette.white,
        border: Border.all(color: PartnerPalette.border),
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: PartnerPalette.black.withValues(alpha: 0.02),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            entry.customerName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: PartnerPalette.heading,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Text(
                  entry.listingName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: PartnerPalette.subtleText,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Text(
                RevenueController.formatRupees(entry.amount),
                style: const TextStyle(
                  color: PartnerPalette.headerGreen,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(
                Icons.calendar_today_outlined,
                size: 11,
                color: PartnerPalette.mutedLabel,
              ),
              const SizedBox(width: 4),
              Text(entry.date, style: PartnerStyle.metricLabel),
            ],
          ),
        ],
      ),
    );
  }
}
