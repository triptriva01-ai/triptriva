import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../widgets/app_bottom_nav.dart';
import '../constants/reservations_constants.dart';
import '../controllers/reservations_controller.dart';
import '../widgets/booking_card.dart';
import '../widgets/reservations_header.dart';
import '../widgets/reservations_search_bar.dart';

/// Page 2 — Reservations.
class ReservationsView extends GetView<ReservationsController> {
  const ReservationsView({super.key});

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: ReservationsPalette.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: ReservationsPalette.white,
        body: Column(
          children: [
            ReservationsHeader(controller: controller),
            const SizedBox(height: ReservationsSizes.headerToSearch),
            ReservationsSearchBar(controller: controller),
            const SizedBox(height: ReservationsSizes.searchToList),
            Expanded(
              child: Obx(() {
                if (controller.isLoading.value) {
                  return const Center(child: CircularProgressIndicator());
                }

                final groups = controller.visibleGroups;
                final offline = controller.isOffline.value;
                if (groups.isEmpty) {
                  final noConnection =
                      offline ||
                      (controller.errorMessage.value.isNotEmpty &&
                          controller.bookings.isEmpty);
                  return RefreshIndicator(
                    onRefresh: controller.loadBookings,
                    child: LayoutBuilder(
                      builder: (context, box) => SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(minHeight: box.maxHeight),
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: ReservationsSizes.pagePadding,
                              ),
                              child: Text(
                                noConnection && controller.bookings.isEmpty
                                    ? ReservationsStrings.offlineEmpty
                                    : ReservationsStrings.emptyMessage,
                                style: ReservationsStyle.empty,
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: controller.loadBookings,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(
                      ReservationsSizes.pagePadding,
                      0,
                      ReservationsSizes.pagePadding,
                      ReservationsSizes.listBottomPadding,
                    ),
                    children: [
                      if (offline) const _OfflineNotice(),
                      for (final group in groups) ...[
                        Text(group.label, style: ReservationsStyle.groupLabel),
                        const SizedBox(
                          height: ReservationsSizes.groupLabelToCards,
                        ),
                        for (final booking in group.bookings) ...[
                          BookingCard(
                            booking: booking,
                            onTap: () => controller.openBooking(booking),
                          ),
                          const SizedBox(height: ReservationsSizes.cardGap),
                        ],
                      ],
                    ],
                  ),
                );
              }),
            ),
          ],
        ),
        bottomNavigationBar: Obx(
          () => AppBottomNav(
            currentIndex: controller.currentTab.value,
            onTap: controller.onTabSelected,
          ),
        ),
      ),
    );
  }
}

/// Says the list is the saved copy, so nobody mistakes it for live data.
class _OfflineNotice extends StatelessWidget {
  const _OfflineNotice();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0xFFFFF4E0),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Icon(Icons.cloud_off, size: 20, color: Color(0xFF8A5A00)),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  ReservationsStrings.offlineNotice,
                  style: TextStyle(fontSize: 13, color: Color(0xFF5C3D00)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
