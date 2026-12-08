import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/models/admin_models.dart';
import '../constants/admin_constants.dart';
import '../controllers/admin_partner_applications_controller.dart';
import '../widgets/admin_shell.dart';

/// Admin — partner applications: Pending / Approved / Rejected.
class AdminPartnerApplicationsView
    extends GetView<AdminPartnerApplicationsController> {
  const AdminPartnerApplicationsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => AdminShell(
        title: AdminStrings.partnerApplications,
        currentIndex: controller.currentTab.value,
        onTabSelected: controller.onTabSelected,
        child: RefreshIndicator(
          onRefresh: controller.load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              AdminSizes.pagePadding,
              16,
              AdminSizes.pagePadding,
              AdminSizes.listBottomPadding,
            ),
            children: [
              Obx(
                () => AdminFilterChips(
                  labels: AdminPartnerApplicationsController.filters,
                  selectedIndex: controller.selectedFilter.value,
                  onSelected: controller.selectFilter,
                ),
              ),
              const SizedBox(height: 20),
              Obx(() {
                if (controller.isLoading.value) {
                  return const Center(child: CircularProgressIndicator());
                }
                final error = controller.errorMessage.value;
                final items = controller.applications.toList();
                if (items.isEmpty) {
                  return Text(
                    error.isNotEmpty ? error : AdminStrings.empty,
                    style: AdminStyle.cardMeta,
                  );
                }
                return Column(
                  children: [
                    for (final application in items) ...[
                      _ApplicationCard(
                        application: application,
                        controller: controller,
                      ),
                      const SizedBox(height: AdminSizes.listGap),
                    ],
                  ],
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}

class _ApplicationCard extends StatelessWidget {
  const _ApplicationCard({required this.application, required this.controller});

  final PartnerApplication application;
  final AdminPartnerApplicationsController controller;

  @override
  Widget build(BuildContext context) {
    return AdminCard(
      child: Obx(() {
        final expanded = controller.expandedId.value == application.id;
        final busy = controller.busyId.value == application.id;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => controller.toggle(application),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          application.businessName,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AdminStyle.cardTitle,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          application.listingTypes.join(' · '),
                          style: AdminStyle.cardCategory,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${AdminStrings.submittedOn} '
                          '${application.submittedAt}',
                          style: AdminStyle.cardMeta,
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    expanded ? Icons.expand_less : Icons.expand_more,
                    color: AdminPalette.navInactive,
                  ),
                ],
              ),
            ),
            if (expanded) ...[
              const SizedBox(height: 12),
              _Detail(
                AdminStrings.contact,
                [
                  application.contactName,
                  application.contactPhone,
                  application.contactEmail,
                ].where((part) => part.isNotEmpty).join('\n'),
              ),
              _Detail(AdminStrings.address, application.address),
              _Detail('GST', application.gstStatus),
              _Detail(
                'PAN',
                application.pan.isEmpty
                    ? ''
                    : application.panVerified
                    ? '${application.pan}  ✓ Verified with Income Tax Dept.'
                          '${application.panName.isEmpty ? '' : '\nName on PAN: ${application.panName}'}'
                    : '${application.pan}  (not verified)',
              ),
              _Detail(
                'Aadhaar',
                application.aadhaarMasked.isEmpty
                    ? ''
                    : '${application.aadhaarMasked}  ✓ Verified via DigiLocker'
                          '${application.aadhaarName.isEmpty ? '' : '\nName on Aadhaar: ${application.aadhaarName}'}',
              ),
              _Detail(
                AdminStrings.listingTypes,
                application.listingTypes.join(', '),
              ),
              if (application.description.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    application.description,
                    style: AdminStyle.cardOwner,
                  ),
                ),
              if (application.documentUrls.isNotEmpty) ...[
                Text(
                  application.identityDocumentType.isEmpty
                      ? AdminStrings.documents
                      : '${AdminStrings.documents} '
                            '(${application.identityDocumentType})',
                  style: AdminStyle.cardMeta,
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    for (var i = 0; i < application.documentUrls.length; i++)
                      TextButton.icon(
                        onPressed: () => controller.openDocument(
                          application.documentUrls[i],
                        ),
                        icon: const Icon(Icons.description_outlined, size: 18),
                        label: Text(AdminStrings.documentLabel(i)),
                      ),
                  ],
                ),
              ],
              _Detail(
                AdminStrings.rejectionReason,
                application.rejectionReason,
              ),
            ],
            if (application.isPending) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: busy
                          ? null
                          : () => controller.reject(application),
                      child: const Text(AdminStrings.reject),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AdminPalette.green,
                      ),
                      onPressed: busy
                          ? null
                          : () => controller.approve(application),
                      child: busy
                          ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AdminPalette.white,
                              ),
                            )
                          : const Text(AdminStrings.approve),
                    ),
                  ),
                ],
              ),
            ],
          ],
        );
      }),
    );
  }
}

/// One labelled line of the expanded details; hidden when empty.
class _Detail extends StatelessWidget {
  const _Detail(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    if (value.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AdminStyle.cardMeta),
          const SizedBox(height: 2),
          Text(value, style: AdminStyle.cardOwner),
        ],
      ),
    );
  }
}
